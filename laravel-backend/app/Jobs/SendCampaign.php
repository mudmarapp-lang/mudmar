<?php

namespace App\Jobs;

use App\Models\User;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendCampaign implements ShouldQueue
{
    use Queueable;

    // Older queued price alerts have null copy and must be discarded.
    public ?array $copy = null;

    public const PER_MINUTE = 60;

    public int $tries = 3;

    public int $afterId = 0;

    public ?int $lastId = null;

    /** @param array{title_ar:string,body_ar:string,title_en:string,body_en:string} $copy */
    public function __construct(public ?int $placeId, array $copy)
    {
        $this->copy = $copy;
        $this->onQueue('promotions');
    }

    public static function fingerprint(array $copy): string
    {
        $fields = [];
        foreach (['title_ar', 'body_ar', 'title_en', 'body_en'] as $key) {
            $fields[] = preg_replace('/\s+/u', ' ', trim($copy[$key]));
        }

        return hash('sha256', json_encode($fields, JSON_THROW_ON_ERROR));
    }

    public function handle(): void
    {
        if (! isset($this->copy)) {
            return;
        }
        $this->lastId ??= (int) User::max('id');
        $hash = self::fingerprint($this->copy);
        $ids = User::where('is_active', true)->where('is_admin', false)
            ->where('id', '>', $this->afterId)->where('id', '<=', $this->lastId)
            ->where(fn ($q) => $q->where('app_notifications', true)->orWhere(fn ($q) => $q->where('email_notifications', true)->whereNotNull('email')))
            ->when($this->placeId, fn ($q) => $q->whereHas('favorites', fn ($f) => $f->where('place_id', $this->placeId)))
            ->whereNotExists(fn ($q) => $q->selectRaw('1')->from('promotion_deliveries')->whereColumn('user_id', 'users.id')
                ->where(fn ($q) => $q->where('offer_hash', $hash)->orWhere('claimed_at', '>', now()->subHours(24))))
            ->orderBy('id')->limit(self::PER_MINUTE + 1)->pluck('id');

        foreach ($ids->take(self::PER_MINUTE) as $id) {
            DeliverCampaign::dispatch($id, $this->placeId, $this->copy);
        }
        if ($ids->count() > self::PER_MINUTE) {
            $next = new self($this->placeId, $this->copy);
            $next->afterId = $ids[self::PER_MINUTE - 1];
            $next->lastId = $this->lastId;
            dispatch($next)->delay(now()->addMinute());
        }
    }
}
