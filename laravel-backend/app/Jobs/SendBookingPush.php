<?php

namespace App\Jobs;

use App\Models\Booking;
use App\Services\FirebasePush;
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
        DB::afterCommit(static function () use ($job) {
            // A queue outage must not turn a committed checkout into an API error.
            rescue(static fn () => Bus::dispatch($job));
        });
    }

    public function handle(FirebasePush $push): void
    {
        $booking = Booking::with(['user', 'place'])->find($this->bookingId);
        if (! $booking?->user) {
            return;
        }
        $venue = $booking->place?->name;
        $location = $venue ? " في {$venue}" : '';
        if ($this->event === 'paid') {
            $payment = $booking->payments()->whereKey($this->paymentId)->where('status', 'paid')->first();
            if (! $payment) {
                return;
            }
            $title = $payment->needs_review ? 'الدفعة قيد المراجعة' : 'تم الدفع بنجاح';
            $body = "استلمنا دفعتك بقيمة {$payment->amount_riyal} ريال لحجزك{$location}.";
            if ($payment->needs_review) {
                $body .= ' سنراجع حالة الحجز.';
            }
        } else {
            // Suppress a delayed confirmation if the booking has since been cancelled.
            if ($booking->status !== $this->event) {
                return;
            }
            [$title, $body] = match ($this->event) {
                'confirmed' => ['تم تأكيد الحجز', "حجزك{$location} مؤكد. يمكنك عرض التفاصيل في حجوزاتي."],
                'cancelled' => ['تم إلغاء الحجز', "أُلغي حجزك{$location}."],
                'expired' => ['انتهى الحجز', "انتهت صلاحية حجزك{$location}."],
                'completed' => ['اكتمل الحجز', "اكتمل حجزك{$location}."],
            };
        }
        $push->send($booking->user, $title, $body, $booking->id);
    }
}
