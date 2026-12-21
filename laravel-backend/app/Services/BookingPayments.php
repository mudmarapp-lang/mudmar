<?php

namespace App\Services;

use App\Jobs\SendBookingPush;
use App\Models\Booking;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class BookingPayments
{
    public function paid(int $booking): int
    {
        return (int) DB::table('payments')->where('booking_id', $booking)->whereIn('status', ['paid', 'partially_refunded', 'refunded'])
            ->selectRaw('COALESCE(SUM(GREATEST(amount_riyal - COALESCE((SELECT SUM(refunds.amount_riyal) FROM refunds WHERE refunds.payment_id = payments.id AND refunds.status = ?), 0), 0)), 0) AS total', ['succeeded'])->value('total');
    }

    public function outstanding(Booking $booking): int
    {
        return max(0, $booking->total_riyal - $this->paid($booking->id));
    }

    public function status(Booking $booking): string
    {
        if ($booking->total_riyal === 0) {
            return 'paid';
        }
        $paid = $this->paid($booking->id);
        if ($booking->payments()->whereIn('status', ['paid', 'partially_refunded', 'refunded'])->whereHas('refunds', fn ($q) => $q->where('status', 'succeeded'))->exists()) {
            return $paid === 0 ? 'refunded' : 'partially_refunded';
        }
        if ($paid >= $booking->total_riyal) {
            return 'paid';
        }
        if ($paid > 0) {
            return 'partial';
        }
        if ($booking->payments()->whereNotNull('gateway_mode')->where('status', 'pending')->exists()) {
            return 'processing';
        }

        return $booking->payments()->whereNotNull('gateway_mode')->latest('id')->value('status') === 'failed' ? 'failed' : 'unpaid';
    }

    public function collect(Booking $booking, User $actor, string $key, int $amount): Payment
    {
        app(OwnerScopeService::class)->authorize($actor, $booking->place_id, 'payments.collect');
        app(OwnerScopeService::class)->authorize($actor, $booking->place_id, 'payments.view');

        return DB::transaction(function () use ($booking, $actor, $key, $amount) {
            $booking = Booking::lockForUpdate()->findOrFail($booking->id);
            $existing = $booking->payments()->where('idempotency_key', $key)->first();
            if ($existing) {
                abort_unless($existing->provider === 'pay_on_arrival' && $existing->amount_riyal === $amount && $existing->status === 'paid', 409);

                return $existing;
            }
            abort_unless(app(BookingLifecycle::class)->status($booking) === 'confirmed', 422);
            abort_if($booking->payments()->whereNotNull('gateway_mode')->where('status', 'pending')->exists()
                || $booking->payments()->where('needs_review', true)->exists(), 409, 'Payment verification is still in progress.');
            app(PaymentService::class)->ensureNoLateOrder($booking);
            abort_unless($amount > 0 && $amount === $this->outstanding($booking), 409, 'The outstanding balance changed.');
            $values = ['provider' => 'pay_on_arrival', 'status' => 'paid', 'amount_riyal' => $amount, 'currency' => $booking->currency, 'idempotency_key' => $key, 'paid_at' => now()];
            $payment = $booking->payments()->where('provider', 'pay_on_arrival')->whereNull('gateway_mode')->where('status', 'pending')->orderBy('id')->first();
            if ($payment) {
                $payment->update($values);
            } else {
                $payment = $booking->payments()->create($values);
            }
            $booking->statusHistory()->create(['changed_by' => $actor->id, 'from_status' => $booking->status, 'to_status' => $booking->status, 'reason' => 'payment_collected']);
            SendBookingPush::schedule($booking, 'paid', $payment->id);

            return $payment;
        });
    }
}
