<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use RuntimeException;

class FirebasePush
{
    private const OAUTH = 'https://oauth2.googleapis.com/token';

    private const SEND = 'https://fcm.googleapis.com/v1/projects/mudmar-67a80/messages:send';

    private function accessToken(?string $rejected = null): string
    {
        $file = config('services.fcm.credentials', '/run/secrets/mudmar-fcm.json');
        if (! is_readable($file)) {
            throw new RuntimeException('FCM credentials unavailable.');
        }
        $credentials = json_decode(file_get_contents($file), true, flags: JSON_THROW_ON_ERROR);
        if (($credentials['project_id'] ?? null) !== 'mudmar-67a80') {
            throw new RuntimeException('Unexpected Firebase project.');
        }
        $key = 'fcm:oauth:'.hash('sha256', $credentials['client_email'].':'.($credentials['private_key_id'] ?? $credentials['private_key']));
        $read = static function () use ($key, $rejected): ?string {
            $cached = Cache::get($key);
            if (! $cached) {
                return null;
            }
            $token = Crypt::decryptString($cached);

            return $token === $rejected ? null : $token;
        };

        return $read() ?? Cache::lock($key.':refresh', 25)->block(18, function () use ($read, $credentials, $key): string {
            if ($token = $read()) {
                return $token;
            }
            Cache::forget($key);

            return $this->authorize($credentials, $key);
        });
    }

    private function authorize(array $credentials, string $key): string
    {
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

        $token = $response->json('access_token');
        $ttl = min(3600, (int) $response->json('expires_in', 3600)) - 300;
        if ($ttl > 0) {
            Cache::put($key, Crypt::encryptString($token), $ttl);
        }

        return $token;
    }

    private function post(array $payload): Response
    {
        $token = $this->accessToken();
        $response = Http::withToken($token)->withoutRedirecting()->timeout(15)->post(self::SEND, $payload);
        if ($response->status() === 401 && $response->json('error.details.0.errorCode') !== 'THIRD_PARTY_AUTH_ERROR') {
            return Http::withToken($this->accessToken($token))->withoutRedirecting()->timeout(15)->post(self::SEND, $payload);
        }

        return $response;
    }

    public function validateConnection(): bool
    {
        return $this->post([
            'validate_only' => true,
            'message' => ['topic' => 'mudmar-validation', 'notification' => ['title' => 'Validation']],
        ])->successful();
    }

    public function send(User $user, string $title, string $body, ?int $bookingId = null): int
    {
        return $this->deliver($user, $title, $body, $bookingId, 'customer');
    }

    public function sendOwner(User $user, string $title, string $body): int
    {
        return $this->deliver($user, $title, $body, null, 'owner-app');
    }

    private function deliver(User $user, string $title, string $body, ?int $bookingId, string $sessionName): int
    {
        if (! $user->is_active || ! $user->app_notifications) {
            return 0;
        }
        $sessions = $user->tokens()->where('name', $sessionName)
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
            $response = $this->post([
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
