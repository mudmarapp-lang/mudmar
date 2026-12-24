<?php

namespace App\Jobs;

use App\Models\Booking;
use App\Models\User;
use App\Services\NotificationDelivery;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\DB;

class CheckAssistantAlert implements ShouldBeUnique, ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public int $uniqueFor = 300;

    public function __construct(public int $id) {}

    public function uniqueId(): string
    {
        return (string) $this->id;
    }

    public function handle(NotificationDelivery $delivery): void
    {
        $query = DB::table('assistant_alerts')->where('id', $this->id)->whereNotNull('booking_id')->where('due_at', '<=', now())->where('expires_at', '>', now());
        $alert = $query->first();
        if (! $alert) {
            return;
        }
        $user = User::find($alert->user_id);
        if (! $user?->is_active || (! $user->app_notifications && ! ($user->email_notifications && $user->email))) {
            $query->delete();

            return;
        }

        $booking = $user->bookings()->where('status', 'confirmed')->whereHas('slotBooking', fn ($q) => $q->where('starts_at', $alert->expires_at))->find($alert->booking_id);
        if (! $booking?->place) {
            $query->delete();

            return;
        }
        $name = $booking->place->name;
        $time = $booking->slotBooking->starts_at->timezone('Asia/Riyadh')->format('Y-m-d H:i');
        // Claim this version before delivery. Keep it pending if no device is registered.
        $claim = now()->addMinutes(5)->startOfSecond();
        if (! $query->where('due_at', $alert->due_at)->update(['due_at' => $claim])) {
            return;
        }
        $claimed = DB::table('assistant_alerts')->where('id', $alert->id)->where('due_at', $claim);
        // A delayed device retry must never start a second reminder fan-out.
        if (! ($user->email_notifications && $user->email) && ! DB::table('fcm_tokens')
            ->whereIn('personal_access_token_id', $user->tokens()->where('name', 'customer')->select('id'))->exists()) {
            $claimed->update(['due_at' => $alert->due_at]);

            return;
        }
        if (! Booking::whereKey($booking->id)->where('status', 'confirmed')->whereNull('reminded_at')
            ->toBase()->update(['reminded_at' => now()])) {
            $claimed->delete();

            return;
        }
        try {
            $delivery->event($user, 'reminder', ['venue' => $name, 'time' => $time], $alert->booking_id, $alert->locale);
        } finally {
            $claimed->delete();
        }
    }
}
