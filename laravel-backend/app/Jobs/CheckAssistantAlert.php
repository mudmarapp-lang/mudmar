<?php

namespace App\Jobs;

use App\Models\User;
use App\Services\FirebasePush;
use App\Services\VenueCatalog;
use Carbon\CarbonImmutable;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Crypt;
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

    public function handle(FirebasePush $push, VenueCatalog $catalog): void
    {
        $query = DB::table('assistant_alerts')->where('id', $this->id)->where('due_at', '<=', now())->where('expires_at', '>', now());
        $alert = $query->first();
        if (! $alert) {
            return;
        }
        $user = User::find($alert->user_id);
        if (! $user?->is_active || ! $user->app_notifications) {
            $query->delete();

            return;
        }
        $english = $alert->locale === 'en';
        if ($alert->booking_id) {
            $booking = $user->bookings()->where('status', 'confirmed')->whereHas('slotBooking', fn ($q) => $q->where('starts_at', $alert->expires_at))->find($alert->booking_id);
            if (! $booking) {
                $query->delete();

                return;
            }
            $name = $booking->place?->name;
            $time = $booking->slotBooking->starts_at->timezone('Asia/Riyadh')->format('Y-m-d H:i');
            $body = $english ? "Booking reminder · $name · $time (Riyadh)" : "تذكير بحجزك · $name · $time بتوقيت الرياض";
        } else {
            $place = $catalog->catalog(Crypt::decrypt($alert->filters), $user)->first();
            if (! $place) {
                return;
            }
            $time = CarbonImmutable::parse($place->slot_preview[0]['starts_at'])->timezone('Asia/Riyadh')->format('Y-m-d H:i');
            $body = $english ? "A slot opened at $place->name · $time (Riyadh). Check before booking." : "توفر موعد في $place->name · $time بتوقيت الرياض. تحقق قبل الحجز.";
        }
        // Claim this version before delivery. Keep it pending if no device is registered.
        $claim = now()->addMinutes(5)->startOfSecond();
        if (! $query->where('due_at', $alert->due_at)->update(['due_at' => $claim])) {
            return;
        }
        $claimed = DB::table('assistant_alerts')->where('id', $alert->id)->where('due_at', $claim);
        try {
            $sent = $push->send($user, $english ? 'Mudmar' : 'مضمار', $body, $alert->booking_id);
        } catch (\Throwable $error) {
            // As with booking pushes, avoid retries after possible partial delivery.
            $claimed->delete();
            throw $error;
        }
        if ($sent > 0) {
            $claimed->delete();
        } else {
            $claimed->update(['due_at' => $alert->due_at]);
        }
    }
}
