<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WalletPass;
use App\Services\AppleWalletService;
use App\Services\WalletService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;

class AppleWalletController extends Controller
{
    private function authorizePass(Request $request, string $type, string $serial): WalletPass
    {
        abort_unless($type === config('wallet.apple.pass_type_id'), 404);
        $pass = WalletPass::where('serial', $serial)->where('apple_issued', true)->firstOrFail();
        abort_unless(hash_equals('ApplePass '.$pass->apple_auth_token, (string) $request->header('Authorization')), 401);

        return $pass;
    }

    public function register(Request $request, string $device, string $type, string $serial): Response
    {
        $pass = $this->authorizePass($request, $type, $serial);
        $token = $request->validate(['pushToken' => 'required|string|regex:/^[a-fA-F0-9]{32,512}$/'])['pushToken'];

        return Cache::lock('wallet:device:'.hash('sha256', $device), 10)->block(3, function () use ($pass, $device, $token) {
            $existing = DB::table('wallet_registrations')->where('wallet_pass_id', $pass->id)->where('device_id', $device)->exists();
            abort_if(! $existing && DB::table('wallet_registrations')->where('device_id', $device)->count() >= 200, 422, 'Device registration limit reached.');
            DB::table('wallet_registrations')->updateOrInsert(['wallet_pass_id' => $pass->id, 'device_id' => $device], ['push_token' => Crypt::encryptString($token)]);

            return response('', $existing ? 200 : 201);
        });
    }

    public function unregister(Request $request, string $device, string $type, string $serial): Response
    {
        $pass = $this->authorizePass($request, $type, $serial);
        DB::table('wallet_registrations')->where('wallet_pass_id', $pass->id)->where('device_id', $device)->delete();

        return response('', 200);
    }

    public function updates(Request $request, string $device, string $type): Response|JsonResponse
    {
        abort_unless($type === config('wallet.apple.pass_type_id'), 404);
        $data = $request->validate(['passesUpdatedSince' => 'sometimes|integer|min:0']);
        // The protocol has no pagination parameters; registration is capped at 200 per device.
        $passes = WalletPass::query()->where('apple_issued', true)
            ->whereIn('id', DB::table('wallet_registrations')->select('wallet_pass_id')->where('device_id', $device))
            ->where('change_id', '>', $data['passesUpdatedSince'] ?? 0)->orderBy('change_id')->orderBy('id')->limit(200)->get(['serial', 'change_id']);
        if ($passes->isEmpty()) {
            return response('', 204);
        }

        return response()->json(['serialNumbers' => $passes->pluck('serial'), 'lastUpdated' => (string) $passes->max('change_id'), 'pagination' => ['count' => $passes->count(), 'limit' => 200, 'has_more' => false]]);
    }

    public function pass(Request $request, string $type, string $serial, WalletService $wallet, AppleWalletService $apple): Response
    {
        $pass = $wallet->refresh($this->authorizePass($request, $type, $serial));

        return response($apple->download($pass), 200, ['Content-Type' => 'application/vnd.apple.pkpass', 'Cache-Control' => 'private, no-store', 'Last-Modified' => $pass->updated_at->toRfc7231String()]);
    }

    public function log(Request $request): Response
    {
        // Do not persist device-provided log messages, which can contain pass credentials.
        $request->validate(['logs' => 'sometimes|array|max:20', 'logs.*' => 'string|max:2000']);

        return response('', 200);
    }
}
