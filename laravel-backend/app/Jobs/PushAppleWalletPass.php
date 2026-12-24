<?php

namespace App\Jobs;

use App\Services\AppleWalletService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class PushAppleWalletPass implements ShouldQueue
{
    use Queueable;

    public int $tries = 6;

    public int $timeout = 30;

    public function __construct(public int $registrationId)
    {
        $this->onQueue('wallets')->afterCommit();
    }

    public function backoff(): array
    {
        return [15, 60, 180, 600, 1800];
    }

    public function handle(AppleWalletService $apple): void
    {
        $apple->push($this->registrationId);
    }
}
