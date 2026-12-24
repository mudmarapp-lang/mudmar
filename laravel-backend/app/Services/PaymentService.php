<?php

namespace App\Services;

use App\Contracts\PaymentGateway;
use App\Jobs\SendBookingPush;
use App\Jobs\VerifyPaymentCallback;
use App\Models\Booking;
use App\Models\Payment;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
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
            abort_unless($booking->total_riyal > 0 && ($booking->confirmation_method === 'online' || $booking->status === 'pending'), 422);
            $active = $booking->payments()->whereNotNull('gateway_mode')->whereIn('status', ['paid', 'pending'])->orderByRaw("CASE WHEN status = 'paid' THEN 0 ELSE 1 END")->orderByDesc('id')->first();
            if ($active) {
                return $active;
            }
            abort_unless(app(BookingLifecycle::class)->canPay($booking) && $this->enabled(), 422);
            $slot = $booking->slotBooking;
            if ($slot) {
                abort_if($slot->hold_expires_at->lte(now()) || $slot->starts_at->lte(now()->addMinutes(self::SESSION_MINUTES)), 422);
            }
            $this->ensureNoLateOrder($booking);
            $fallback = $booking->confirmation_method === 'whatsapp' ? 'whatsapp' : 'pay_on_arrival';
            // Exclude manual confirmation while checkout is open. Gateway errors roll this back.
            if ($booking->confirmation_method !== 'online') {
                $booking->update(['confirmation_method' => 'online']);
            }
            $provider = config('payments.default');
            $mode = config('payments.gateways')[$provider]['mode'];
            $payment = $booking->payments()->create([
                'fallback_method' => $fallback, 'provider' => $provider, 'gateway_mode' => $mode, 'amount_riyal' => $booking->total_riyal,
                'currency' => $booking->currency, 'idempotency_key' => (string) Str::uuid(), 'status' => 'pending',
                'checkout_expires_at' => now()->addMinutes(self::SESSION_MINUTES),
                'review_after' => now()->addMinutes(self::SESSION_MINUTES + config('mudmar.payment_review_minutes')),
            ]);
            try {
                $url = $this->gateway($provider, $mode)->checkout($payment, $language);
            } catch (ConnectionException) {
                abort(503, __('Payment verification is still in progress.'));
            }
            $payment->update(['checkout_url' => $url]);
            if ($slot) {
                // Allow the scheduler to reconcile the order after checkout expires.
                $slot->update(['hold_expires_at' => $payment->checkout_expires_at->copy()->addMinutes(3)->max($slot->hold_expires_at)->min($slot->starts_at)]);
            }

            $booking->update(['pending_expires_at' => $slot?->hold_expires_at ?? $payment->checkout_expires_at->copy()->addMinutes(3)->max(app(BookingLifecycle::class)->deadline($booking))]);

            return $payment;
        });
    }

    // A recently closed hosted page can still produce a delayed order.
    // Called under the booking lock before collecting payment at the venue or retrying.
    public function ensureNoLateOrder(Booking $booking): void
    {
        $closed = $booking->payments()->whereNotNull('gateway_mode')->where('status', 'failed')
            ->whereNull('provider_reference')->where('checkout_expires_at', '>=', now()->subMinutes(3));
        foreach ($closed->lazyById(10) as $payment) {
            try {
                $order = $this->gateway($payment->provider, $payment->gateway_mode)->lookup($payment);
            } catch (ConnectionException) {
                abort(503, __('Payment verification is still in progress.'));
            }
            abort_if($order && $order['status'] !== 'failed', 409, __('Payment verification is still in progress.'));
        }
    }

    public function callback(Payment $payment, array $payload): void
    {
        $this->gateway($payment->provider, $payment->gateway_mode)->verifyCallback($payment, $payload);
        $event = $payment->webhookEvents()->firstOrCreate(['provider' => $payment->provider, 'event_id' => hash('sha256', json_encode($payload, JSON_THROW_ON_ERROR))], ['payload' => ['reference' => $payment->idempotency_key]]);
        // Persist authenticated callbacks before acknowledging them. The minute
        // reconciler also covers a lost dispatch or a worker outage.
        if ($event->wasRecentlyCreated) {
            rescue(fn () => Bus::dispatch(new VerifyPaymentCallback($event->id)));
        }
    }

    public function check(Payment $payment, bool $recheck = false, bool $closed = false): Payment
    {
        $through = now();
        $result = $this->verifyOrder($payment, $recheck, $closed);
        if ($result->status === 'paid' || ($recheck && $result->status === 'failed')) {
            $result->webhookEvents()->whereNull('processed_at')->where('created_at', '<=', $through)->update(['processed_at' => now()]);
        }

        return $result;
    }

    private function verifyOrder(Payment $payment, bool $recheck, bool $closed): Payment
    {
        if ($payment->status !== 'pending' && ! ($recheck && $payment->status === 'failed')) {
            return $payment;
        }
        if (($payment->review_after ?? $payment->checkout_expires_at->copy()->addMinutes(config('mudmar.payment_review_minutes')))->lte(now())) {
            Payment::whereKey($payment->id)->where('status', 'pending')->update(['needs_review' => true]);
        }
        try {
            $order = $this->gateway($payment->provider, $payment->gateway_mode)->lookup($payment);
        } catch (ConnectionException) {
            // A transport failure is never evidence that a checkout was abandoned.
            Log::warning('Payment lookup deferred', ['payment_id' => $payment->id]);
            if ($recheck) {
                throw new \RuntimeException('Payment lookup temporarily unavailable.');
            }

            return $payment->refresh();
        }

        return DB::transaction(function () use ($payment, $order, $closed) {
            $booking = Booking::lockForUpdate()->findOrFail($payment->booking_id);
            $payment = Payment::lockForUpdate()->findOrFail($payment->id);
            if (! in_array($payment->status, ['pending', 'failed'], true)) {
                return $payment;
            }
            if ($order && $payment->provider_reference && $payment->provider_reference !== $order['order_id']) {
                abort(409);
            }
            $status = $order['status'] ?? 'pending';
            // An explicit close can release a session only when the gateway has no order.
            // Never treat an in-flight order or a lookup error as a declined payment.
            $abandoned = ! $order && ! $payment->provider_reference
                && ($closed || $payment->checkout_expires_at->lte(now()->subMinutes(2)));
            if ($status === 'pending' && ! $abandoned) {
                if (($payment->review_after ?? $payment->checkout_expires_at->copy()->addMinutes(config('mudmar.payment_review_minutes')))->lte(now())) {
                    $payment->update(['needs_review' => true, 'checkout_url' => null]);
                }
                if ($order && ($payment->status === 'pending' || ! $payment->provider_reference)) {
                    $payment->update(['status' => 'pending', 'provider_reference' => $order['order_id']]);
                    if ($booking->status === 'pending') {
                        $booking->update(['confirmation_method' => 'online']);
                    }
                }

                return $payment;
            }
            if ($abandoned || $status === 'failed') {
                if ($payment->status === 'pending') {
                    $payment->update(['status' => 'failed', 'provider_reference' => $order['order_id'] ?? null, 'checkout_url' => null, 'needs_review' => false]);
                    SendBookingPush::schedule($booking, 'failed', $payment->id);
                    if ($booking->status === 'pending' && $booking->confirmation_method === 'online'
                        && ! $booking->payments()->whereIn('status', ['pending', 'paid'])->exists()) {
                        $booking->update(['confirmation_method' => $payment->fallback_method ?? 'pay_on_arrival']);
                    }
                }

                return $payment;
            }
            $slot = $booking->slotBooking;
            $review = app(BookingLifecycle::class)->status($booking) !== 'pending'
                || $booking->payments()->whereKeyNot($payment->id)->whereIn('status', ['pending', 'paid'])->exists()
                || ($slot && (! $slot->blocks_availability || $slot->starts_at->isPast()));
            $payment->update(['status' => 'paid', 'provider_reference' => $order['order_id'], 'paid_at' => now(), 'checkout_url' => null, 'needs_review' => $review]);
            SendBookingPush::schedule($booking, 'paid', $payment->id);
            if (! $review) {
                $booking->update(['confirmation_method' => 'online']);
                app(BookingService::class)->confirmPaid($booking);
            }

            return $payment;
        });
    }
}
