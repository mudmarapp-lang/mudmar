<?php

namespace App\Jobs;

use App\Models\Booking;
use App\Models\Refund;
use App\Services\FirebasePush;
use App\Services\NotificationDelivery;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\DB;

class SendBookingPush implements ShouldQueue
{
    use Queueable;

    // A retry after partial delivery could duplicate alerts on other devices.
    public int $tries = 1;

    public function __construct(public int $bookingId, public string $event, public ?int $paymentId = null) {}

    public static function schedule(Booking $booking, string $event, ?int $paymentId = null): void
    {
        $job = new self($booking->id, $event, $paymentId);
        if ($event === 'review') {
            $job->delay(now()->addMinutes(30));
        }
        DB::afterCommit(static function () use ($job) {
            // A queue outage must not turn a committed checkout into an API error.
            rescue(static fn () => Bus::dispatch($job));
        });
    }

    public function handle(FirebasePush $push): void
    {
        $booking = Booking::with(['user', 'place' => fn ($q) => $q->withTrashed()])->find($this->bookingId);
        if (! $booking?->user) {
            return;
        }
        $values = ['venue' => $booking->place->name];
        $event = $this->event;
        if ($event === 'refund') {
            $refund = Refund::whereHas('payment', fn ($q) => $q->where('booking_id', $booking->id))
                ->where('status', 'succeeded')->find($this->paymentId);
            if (! $refund) {
                return;
            }
            $values['amount'] = $refund->amount_riyal;
        } elseif (in_array($event, ['paid', 'failed'], true)) {
            $payment = $booking->payments()->whereKey($this->paymentId)->where('status', $event)->first();
            if (! $payment || ($event === 'failed' && $booking->payments()->where('status', 'paid')->exists())) {
                return;
            }
            $values['amount'] = $payment->amount_riyal;
            if ($event === 'paid' && $payment->needs_review) {
                $event = 'checking';
            }
        } elseif ($event === 'review') {
            if ($booking->status !== 'completed' || $booking->review()->exists() || $booking->place->status !== 'published' || $booking->place->trashed() || ! $booking->place->organization?->is_active) {
                return;
            }
        } elseif ($booking->status !== $event) {
            return;
        }
        if (! NotificationDelivery::claim("booking:$this->bookingId:$this->event:$this->paymentId")) {
            return;
        }
        (new NotificationDelivery($push))->event($booking->user, $event, $values, $booking->id);
    }
}
