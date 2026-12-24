<?php

namespace App\Services;

use App\Jobs\SendNoticeEmail;
use App\Models\User;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\DB;

class NotificationDelivery
{
    public function __construct(private FirebasePush $push) {}

    // Claim before any external side effect. Even after a lost provider
    // response or queue redelivery, only one worker can start this event.
    public static function claim(string $key): bool
    {
        return DB::table('notification_claims')->insertOrIgnore(['claim' => $key]) === 1;
    }

    public function event(User $user, string $event, array $values, ?int $bookingId = null, ?string $fallback = null): int
    {
        $owner = in_array($event, ['owner', 'owner_request'], true);
        $language = ($owner ? $user->owner_notification_locale : $user->notification_locale) ?? $fallback ?? 'ar';
        [$title, $body] = __("notices.$event", $values, $language);

        return $this->send($user, $title, $body, $language, $bookingId, $owner);
    }

    public function send(User $user, string $title, string $body, string $language, ?int $bookingId = null, bool $owner = false, bool $promotion = false): int
    {
        if (! $user->is_active) {
            return 0;
        }
        $sent = (int) $this->email($user, $title, $body, $language, $promotion);
        if ($user->app_notifications) {
            $sent += $owner ? $this->push->sendOwner($user, $title, $body) : $this->push->send($user, $title, $body, $bookingId);
        }

        return $sent;
    }

    public function email(User $user, string $title, string $body, string $language, bool $promotion = false): bool
    {
        if (! $user->is_active || ! $user->email_notifications || ! $user->email) {
            return false;
        }
        try {
            Bus::dispatch(new SendNoticeEmail($user->id, $user->email, $title, $body, $language, $promotion));

            return true;
        } catch (\Throwable $error) {
            report($error);

            return false;
        }
    }
}
