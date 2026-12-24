<?php

namespace App\Jobs;

use App\Models\WalletPass;
use App\Services\AppleWalletService;
use App\Services\GoogleWalletService;
use App\Services\WalletService;
use Illuminate\Contracts\Queue\ShouldBeUniqueUntilProcessing;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Cache;

class SyncWalletPass implements ShouldBeUniqueUntilProcessing, ShouldQueue
{
    use Queueable;

    public int $uniqueFor = 900;

    public function uniqueId(): string
    {
        return (string) $this->passId;
    }

    public int $tries = 6;

    public int $timeout = 50;

    public function __construct(public int $passId)
    {
        $this->onQueue('wallets')->afterCommit();
    }

    public function backoff(): array
    {
        return [15, 60, 180, 600, 1800];
    }

    public function handle(WalletService $wallet, AppleWalletService $apple, GoogleWalletService $google): void
    {
        $lock = Cache::lock('wallet:sync:'.$this->passId, 150);
        if (! $lock->get()) {
            $this->release(20);

            return;
        }
        try {
            $pass = WalletPass::find($this->passId);
            if (! $pass) {
                return;
            }
            $pass = $wallet->refresh($pass);
            $failure = null;
            try {
                if ($pass->google_issued && $pass->google_synced_hash !== $pass->snapshot_hash && $google->available()) {
                    $google->sync($pass);
                }
            } catch (\Throwable $exception) {
                $failure = $exception;
            }
            try {
                if ($pass->apple_issued && $pass->apple_synced_hash !== $pass->snapshot_hash && $apple->available()) {
                    $apple->notify($pass);
                }
            } catch (\Throwable $exception) {
                $failure ??= $exception;
            }
            if ($failure) {
                throw $failure;
            }
        } finally {
            $lock->release();
        }
    }
}
