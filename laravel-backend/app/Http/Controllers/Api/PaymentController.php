<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Payment;
use App\Services\BookingLifecycle;
use App\Services\PaymentService;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class PaymentController extends Controller
{
    public function __construct(private PaymentService $payments) {}

    public function options(): array
    {
        return ['online' => $this->payments->enabled()];
    }

    public function start(Request $request, Booking $booking): array
    {
        abort_unless($booking->user_id === $request->user()->id, 403);
        $data = $request->validate(['language' => 'sometimes|in:ar,en']);
        $payment = $this->payments->start($booking, $data['language'] ?? 'ar');
        $booking = $payment->booking;

        return [
            'reference' => $payment->idempotency_key,
            'checkout_url' => app(BookingLifecycle::class)->status($booking) === 'pending' && ! $payment->needs_review && $payment->status === 'pending' && $payment->checkout_expires_at->isFuture() ? $payment->checkout_url : null,
            'return_url' => rtrim(config('payments.url') ?: config('app.url'), '/').route('payments.return', $payment->idempotency_key, false),
        ];
    }

    public function check(Request $request, Payment $payment): array
    {
        abort_unless($payment->gateway_mode && $payment->booking->user_id === $request->user()->id, 403);
        $request->validate(['closed' => 'sometimes|boolean']);
        $payment = $this->payments->check($payment, closed: $request->boolean('closed'));
        $booking = $payment->booking;

        $state = app(BookingLifecycle::class)->snapshot($booking);

        return array_merge($state, ['status' => $payment->needs_review ? 'review' : $payment->status,
            'confirmed' => $state['booking_status'] === 'confirmed',
            'retryable' => $payment->status === 'failed' && app(BookingLifecycle::class)->canPay($booking)]);
    }

    public function callback(Request $request, Payment $payment): Response
    {
        abort_unless($payment->gateway_mode, 404);
        $this->payments->callback($payment, $request->json()->all());

        return response()->noContent();
    }

    public function complete(): Response
    {
        return response()->noContent();
    }
}
