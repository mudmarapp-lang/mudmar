<?php

namespace App\Jobs;

use App\Mail\AppNotice;
use App\Models\User;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Mail;

class SendNoticeEmail implements ShouldBeEncrypted, ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public function __construct(
        public int $userId,
        private string $recipient,
        private string $title,
        private string $body,
        private string $language,
        private bool $promotion = false,
    ) {
        $this->onQueue($promotion ? 'promotion-emails' : 'emails')->afterCommit();
    }

    public function handle(): void
    {
        $user = User::find($this->userId);
        if (! $user?->is_active || ! $user->email_notifications || $user->email !== $this->recipient || ($this->promotion && $user->is_admin)) {
            return;
        }

        Mail::to($user->email)->send(new AppNotice($this->title, $this->body, $this->language));
    }
}
