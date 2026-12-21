<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Jobs\SyncWalletPass;
use App\Models\Booking;
use App\Models\WalletPass;
use App\Services\AppleWalletService;
use App\Services\BookingAccessService;
use App\Services\GoogleWalletService;
use App\Services\WalletService;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\URL;

class WalletController extends Controller
{
    public function show(Request $request, Booking $booking, BookingAccessService $access, AppleWalletService $apple, GoogleWalletService $google): array
    {
        abort_unless($booking->user_id === $request->user()->id, 403);
        $eligible = $access->eligible($booking);

        return ['eligible' => $eligible, 'apple' => $eligible && $apple->available(), 'google' => $eligible && $this->googleAvailable($google, $booking)];
    }

    public function store(Request $request, Booking $booking, WalletService $wallet, AppleWalletService $apple, GoogleWalletService $google): array
    {
        abort_unless($booking->user_id === $request->user()->id, 403);
        $provider = $request->validate(['provider' => 'required|in:apple,google'])['provider'];
        abort_unless($provider === 'apple' ? $apple->available() : $this->googleAvailable($google, $booking), 503, 'Wallet provider is not configured.');
        $pass = $wallet->issue($booking, $provider);
        SyncWalletPass::dispatch($pass->id);
        if ($provider === 'apple') {
            return ['url' => URL::temporarySignedRoute('wallet.apple.download', now()->addMinutes(5), ['serial' => $pass->serial])];
        }
        Cache::lock('wallet:sync:'.$pass->id, 150)->block(5, function () use ($wallet, $google, $pass) {
            $fresh = $wallet->refresh($pass);
            if ($fresh->google_synced_hash !== $fresh->snapshot_hash) {
                $google->sync($fresh);
            }
        });

        return ['url' => $google->saveUrl($pass)];
    }

    private function googleAvailable(GoogleWalletService $google, Booking $booking): bool
    {
        $tester = config('wallet.google.test_user_id');

        return ($tester === null || (string) $tester === (string) $booking->user_id)
            && $google->available();
    }

    public function download(string $serial, WalletService $wallet, AppleWalletService $apple): Response
    {
        $pass = WalletPass::where('serial', $serial)->where('apple_issued', true)->firstOrFail();

        return response($apple->download($wallet->refresh($pass)), 200, ['Content-Type' => 'application/vnd.apple.pkpass', 'Content-Disposition' => 'attachment; filename="mudmar.pkpass"', 'Cache-Control' => 'private, no-store']);
    }
}
