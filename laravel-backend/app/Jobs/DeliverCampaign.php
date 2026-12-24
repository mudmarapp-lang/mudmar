<?php

namespace App\Jobs;

use App\Models\Place;
use App\Models\User;
use App\Services\NotificationDelivery;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;

class DeliverCampaign implements ShouldQueue
{
    use Queueable;

    // Older queued price alerts have null copy and must be discarded.
    public ?array $copy = null;

    // Throttling releases count as attempts. Never retry a provider exception.
    public int $tries = 0;

    public int $maxExceptions = 1;

    public function __construct(public int $userId, public ?int $placeId, array $copy)
    {
        $this->copy = $copy;
        $this->onQueue('promotions');
    }

    public function handle(NotificationDelivery $delivery): void
    {
        if (! isset($this->copy)) {
            return;
        }

        $hash = SendCampaign::fingerprint($this->copy);
        $user = DB::transaction(function () use ($hash): ?User {
            $user = User::where('is_active', true)->where('is_admin', false)->lockForUpdate()->find($this->userId);
            if (! $user || (! $user->app_notifications && ! ($user->email_notifications && $user->email))) {
                return null;
            }
            if ($this->placeId && ! Place::whereKey($this->placeId)->where('status', 'published')
                ->whereHas('organization', fn ($q) => $q->where('is_active', true))
                ->whereHas('favorites', fn ($q) => $q->where('user_id', $user->id))->exists()) {
                return null;
            }
            if (DB::table('promotion_deliveries')->where('user_id', $user->id)
                ->where(fn ($q) => $q->where('offer_hash', $hash)->orWhere('claimed_at', '>', now()->subHours(24)))->exists()) {
                return null;
            }
            $key = 'promotions:recipients';
            if (RateLimiter::hit($key, 60) > SendCampaign::PER_MINUTE) {
                $this->release(max(1, RateLimiter::availableIn($key) + 1));

                return null;
            }

            // Claim before external calls so a worker crash cannot repeat a partial send.
            DB::table('promotion_deliveries')->insert(['user_id' => $user->id, 'offer_hash' => $hash, 'claimed_at' => now()]);

            return $user;
        });
        if (! $user) {
            return;
        }

        $language = $user->notification_locale ?? 'ar';
        $delivery->send($user, $this->copy["title_$language"], $this->copy["body_$language"], $language, promotion: true);
    }
}
