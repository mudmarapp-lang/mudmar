<?php

namespace App\Jobs;

use App\Mail\AppNotice;
use App\Models\User;
use App\Services\NotificationDelivery;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;

class SendNoticeEmail implements ShouldBeEncrypted, ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    private ?string $deliveryId = null;

    public function __construct(
        public int $userId,
        private string $recipient,
        private string $title,
        private string $body,
        private string $language,
        private bool $promotion = false,
    ) {
        $this->deliveryId = (string) Str::uuid();
        $this->onQueue($promotion ? 'promotion-emails' : 'emails')->afterCommit();
    }

    public function handle(): void
    {
        $user = User::find($this->userId);
        if (! $user?->is_active || ! $user->email_notifications || $user->email !== $this->recipient || ($this->promotion && $user->is_admin)) {
            return;
        }

        $id = $this->deliveryId ?? $this->job?->uuid();
        if ($id && ! NotificationDelivery::claim("email:$id")) {
            return;
        }
        Mail::to($user->email)->send(new AppNotice($this->title, $this->body, $this->language));
    }
}
