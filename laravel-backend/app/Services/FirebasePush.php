<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use RuntimeException;

class FirebasePush
{
    private const OAUTH = 'https://oauth2.googleapis.com/token';

    private const SEND = 'https://fcm.googleapis.com/v1/projects/mudmar-67a80/messages:send';

    private function accessToken(): string
    {
        $file = config('services.fcm.credentials', '/run/secrets/mudmar-fcm.json');
        if (! is_readable($file)) {
            throw new RuntimeException('FCM credentials unavailable.');
        }
        $credentials = json_decode(file_get_contents($file), true, flags: JSON_THROW_ON_ERROR);
        if (($credentials['project_id'] ?? null) !== 'mudmar-67a80') {
            throw new RuntimeException('Unexpected Firebase project.');
        }
        $encode = static fn (string $value) => rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
        $claims = [
            'iss' => $credentials['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => self::OAUTH, 'iat' => time(), 'exp' => time() + 3600,
        ];
        $jwt = $encode('{"alg":"RS256","typ":"JWT"}').'.'.$encode(json_encode($claims, JSON_THROW_ON_ERROR));
        if (! openssl_sign($jwt, $signature, $credentials['private_key'], OPENSSL_ALGO_SHA256)) {
            throw new RuntimeException('FCM signing failed.');
        }
        $response = Http::asForm()->withoutRedirecting()->timeout(15)->post(self::OAUTH, [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $jwt.'.'.$encode($signature),
        ]);
        if (! $response->successful() || ! $response->json('access_token')) {
            throw new RuntimeException('FCM authorization failed.');
        }

        return $response->json('access_token');
    }

    public function validateConnection(): bool
    {
        return Http::withToken($this->accessToken())->withoutRedirecting()->timeout(15)->post(self::SEND, [
            'validate_only' => true,
            'message' => ['topic' => 'mudmar-validation', 'notification' => ['title' => 'Validation']],
        ])->successful();
    }

    public function send(User $user, string $title, string $body, ?int $bookingId = null): int
    {
        if (! $user->is_active || ! $user->app_notifications) {
            return 0;
        }
        $sessions = $user->tokens()->where('name', 'customer')
            ->where(fn ($query) => $query->whereNull('expires_at')->orWhere('expires_at', '>', now()))
            ->when(config('sanctum.expiration'), fn ($query, $minutes) => $query->where('created_at', '>', now()->subMinutes($minutes)))
            ->select('id');
        $devices = DB::table('fcm_tokens')->whereIn('personal_access_token_id', $sessions)->lazyById(50, 'personal_access_token_id');
        $message = ['notification' => compact('title', 'body')];
        if ($bookingId !== null) {
            $message['data'] = ['booking_id' => (string) $bookingId];
        }
        $sent = 0;
        $failed = 0;
        foreach ($devices as $device) {
            $access ??= $this->accessToken();
            $response = Http::withToken($access)->withoutRedirecting()->timeout(15)->post(self::SEND, [
                'message' => ['token' => $device->token, ...$message],
            ]);
            if ($response->successful()) {
                $sent++;
            } elseif ($response->json('error.details.0.errorCode') === 'UNREGISTERED') {
                DB::table('fcm_tokens')->where('personal_access_token_id', $device->personal_access_token_id)->where('token', $device->token)->delete();
            } else {
                $failed++;
            }
        }
        if ($failed) {
            throw new RuntimeException("FCM accepted {$sent}, failed {$failed}.");
        }

        return $sent;
    }
}
