<?php

namespace App\Jobs;

use App\Models\Booking;
use App\Services\BookingLifecycle;
use App\Services\NotificationDelivery;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Database\Query\Builder;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\DB;

class SendReminder implements ShouldBeUnique, ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public int $uniqueFor = 300;

    public function __construct(public int $bookingId) {}

    public function uniqueId(): string
    {
        return (string) $this->bookingId;
    }

    public static function due(): void
    {
        $now = now()->toImmutable();
        $eligible = DB::table('bookings as b')->where('b.status', 'confirmed')->whereNull('b.reminded_at');
        $slots = (clone $eligible)->join('slot_bookings as s', 's.booking_id', '=', 'b.id')
            ->where('s.starts_at', '>', $now)->where('s.starts_at', '<=', $now->addHour())
            ->whereNotExists(fn ($q) => $q->selectRaw('1')->from('assistant_alerts')->whereColumn('booking_id', 'b.id'));
        $packages = $eligible->join('package_bookings as p', 'p.booking_id', '=', 'b.id')
            ->join('customer_packages as c', 'c.package_booking_id', '=', 'p.id')
            ->where('c.status', 'active')->where(fn ($q) => $q->whereNull('c.remaining_sessions')->orWhere('c.remaining_sessions', '>', 0))
            ->where('c.expires_at', '>', $now)->where('c.expires_at', '<=', $now->addDay());

        self::dispatchWindow($slots, 's.starts_at', 's.booking_id');
        self::dispatchWindow($packages, 'c.expires_at', 'c.package_booking_id');
    }

    private static function dispatchWindow(Builder $query, string $time, string $key): void
    {
        $query->select(['b.id', "$time as due", "$key as cursor_id"])->orderBy($time)->orderBy($key)->limit(100);
        $last = null;
        do {
            $page = (clone $query)->when($last, fn ($q) => $q->whereRaw("($time, $key) > (?, ?)", [$last->due, $last->cursor_id]))->get();
            foreach ($page as $booking) {
                self::dispatch($booking->id);
            }
            $last = $page->last();
        } while ($page->count() === 100);
    }

    public function handle(NotificationDelivery $delivery, BookingLifecycle $lifecycle): void
    {
        $booking = Booking::with('user', 'place', 'slotBooking', 'packageBooking.customerPackage')->find($this->bookingId);
        if (! $booking?->user || ! $booking->place || $booking->reminded_at || $lifecycle->status($booking) !== 'confirmed') {
            return;
        }
        $slot = $booking->slotBooking;
        $membership = $booking->packageBooking?->customerPackage;
        $time = $slot?->starts_at ?? $membership?->expires_at;
        if (! $time || ! $time->isFuture() || $time->gt($slot ? now()->addHour() : now()->addDay()) || (! $slot && $membership->status !== 'active')) {
            return;
        }
        if (DB::table('assistant_alerts')->where('booking_id', $booking->id)->exists()) {
            return;
        }
        if (Booking::whereKey($booking->id)->where('status', 'confirmed')->whereNull('reminded_at')->toBase()->update(['reminded_at' => now()])) {
            $delivery->event($booking->user, $slot ? 'reminder' : 'membership', [
                'venue' => $booking->place->name, 'time' => $time->timezone('Asia/Riyadh')->format('Y-m-d H:i'),
            ], $booking->id);
        }
    }
}
