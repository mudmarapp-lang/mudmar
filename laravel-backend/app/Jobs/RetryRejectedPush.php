<?php

namespace App\Jobs;

use App\Services\FirebasePush;
use App\Services\NotificationDelivery;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Str;

class RetryRejectedPush implements ShouldBeEncrypted, ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    private string $deliveryId;

    public function __construct(
        public int $userId,
        public int $sessionId,
        public string $tokenHash,
        public string $sessionName,
        public array $message,
    ) {
        $this->deliveryId = (string) Str::uuid();
    }

    public function handle(FirebasePush $push): void
    {
        if (NotificationDelivery::claim("retry:$this->deliveryId")) {
            $push->retryRejected($this);
        }
    }
}
