<?php

namespace App\Services;

use App\Contracts\PaymentGateway;
use App\Models\Booking;
use App\Models\Payment;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class PaymentService
{
    public const SESSION_MINUTES = 15;

    private function gateway(string $provider, string $mode): PaymentGateway
    {
        $config = config('payments.gateways')[$provider] ?? [];
        $driver = $config['driver'] ?? null;
        $credentials = $config[$mode] ?? [];
        abort_unless(is_string($driver) && is_a($driver, PaymentGateway::class, true) && filled($credentials['key'] ?? null) && filled($credentials['password'] ?? null), 503);

        return app()->makeWith($driver, $credentials);
    }

    public function enabled(): bool
    {
        $provider = config('payments.default');
        $config = config('payments.gateways')[$provider] ?? [];
        $credentials = $config[$config['mode'] ?? ''] ?? [];

        return filled($credentials['key'] ?? null) && filled($credentials['password'] ?? null) && str_starts_with(config('payments.url') ?: config('app.url'), 'https://');
    }

    public function start(Booking $booking, string $language): Payment
    {
        return DB::transaction(function () use ($booking, $language) {
            $booking = Booking::lockForUpdate()->findOrFail($booking->id);
            abort_unless($booking->confirmation_method === 'online' && $booking->total_riyal > 0, 422);
            $active = $booking->payments()->whereIn('status', ['paid', 'pending'])->orderByRaw("CASE WHEN status = 'paid' THEN 0 ELSE 1 END")->orderByDesc('id')->first();
            if ($active) {
                return $active;
            }
            abort_unless($booking->status === 'pending' && $this->enabled(), 422);
            $slot = $booking->slotBooking;
            if ($slot) {
                abort_if($slot->hold_expires_at->isPast() || $slot->starts_at->lte(now()->addMinutes(self::SESSION_MINUTES)), 422);
            }
            $provider = config('payments.default');
            $mode = config('payments.gateways')[$provider]['mode'];
            $payment = $booking->payments()->create([
                'provider' => $provider, 'gateway_mode' => $mode, 'amount_riyal' => $booking->total_riyal,
                'currency' => $booking->currency, 'idempotency_key' => (string) Str::uuid(), 'status' => 'pending',
                'checkout_expires_at' => now()->addMinutes(self::SESSION_MINUTES),
            ]);
            $url = $this->gateway($provider, $mode)->checkout($payment, $language);
            $payment->update(['checkout_url' => $url]);
            if ($slot) {
                // Allow the scheduler to reconcile the order after checkout expires.
                $slot->update(['hold_expires_at' => $payment->checkout_expires_at->copy()->addMinutes(3)->min($slot->starts_at)]);
            }

            return $payment;
        });
    }

    public function callback(Payment $payment, array $payload): void
    {
        $this->gateway($payment->provider, $payment->gateway_mode)->verifyCallback($payment, $payload);
        $event = $payment->webhookEvents()->firstOrCreate(['provider' => $payment->provider, 'event_id' => hash('sha256', json_encode($payload, JSON_THROW_ON_ERROR))], ['payload' => ['reference' => $payment->idempotency_key]]);
        if (! $event->processed_at) {
            $result = $this->check($payment, true);
            if ($result->status !== 'pending') {
                $event->update(['processed_at' => now()]);
            }
        }
    }

    public function check(Payment $payment, bool $callback = false): Payment
    {
        if ($payment->status !== 'pending' && ! ($callback && $payment->status === 'failed')) {
            return $payment;
        }
        $order = $this->gateway($payment->provider, $payment->gateway_mode)->lookup($payment);

        return DB::transaction(function () use ($payment, $order) {
            $booking = Booking::lockForUpdate()->findOrFail($payment->booking_id);
            $payment = Payment::lockForUpdate()->findOrFail($payment->id);
            if (! in_array($payment->status, ['pending', 'failed'], true)) {
                return $payment;
            }
            if ($order && $payment->provider_reference && $payment->provider_reference !== $order['order_id']) {
                abort(409);
            }
            $status = $order['status'] ?? 'pending';
            if ($status === 'pending') {
                if (! $order && $payment->checkout_expires_at->lte(now()->subMinutes(2))) {
                    $payment->update(['status' => 'failed', 'checkout_url' => null]);
                }

                return $payment;
            }
            if ($status === 'failed') {
                $payment->update(['status' => 'failed', 'provider_reference' => $order['order_id'], 'checkout_url' => null]);

                return $payment;
            }
            $slot = $booking->slotBooking;
            $review = $booking->status !== 'pending' || ($slot && (! $slot->blocks_availability || $slot->starts_at->isPast()));
            $payment->update(['status' => 'paid', 'provider_reference' => $order['order_id'], 'paid_at' => now(), 'checkout_url' => null, 'needs_review' => $review]);
            if (! $review) {
                app(BookingService::class)->confirmPaid($booking);
            }

            return $payment;
        });
    }
}
