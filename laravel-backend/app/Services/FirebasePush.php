<?php

namespace App\Services;

use App\Jobs\RetryRejectedPush;
use App\Models\User;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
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
        $message = ['notification' => compact('title', 'body')];
        if ($bookingId !== null) {
            $message['data'] = ['booking_id' => (string) $bookingId];
        }
        $sent = 0;
        $devices = $this->devices($user, $sessionName)->lazyById(50, 'personal_access_token_id');
        foreach ($devices as $device) {
            if ($this->sendDevice($user, $sessionName, $device, $message, true)) {
                $sent++;
            }
        }

        return $sent;
    }

    private function devices(User $user, string $sessionName): Builder
    {
        $sessions = $user->tokens()->where('name', $sessionName)
            ->where(fn ($query) => $query->whereNull('expires_at')->orWhere('expires_at', '>', now()))
            ->when(config('sanctum.expiration'), fn ($query, $minutes) => $query->where('created_at', '>', now()->subMinutes($minutes)))
            ->select('id');

        return DB::table('fcm_tokens')->whereIn('personal_access_token_id', $sessions);
    }

    public function retryRejected(RetryRejectedPush $retry): void
    {
        $user = User::find($retry->userId);
        if (! $user?->is_active || ! $user->app_notifications) {
            return;
        }
        $device = $this->devices($user, $retry->sessionName)
            ->where('personal_access_token_id', $retry->sessionId)->first();
        if ($device && hash_equals($retry->tokenHash, hash('sha256', $device->token))) {
            $this->sendDevice($user, $retry->sessionName, $device, $retry->message, false);
        }
    }

    private function sendDevice(User $user, string $sessionName, object $device, array $message, bool $allowRetry): bool
    {
        try {
            $response = $this->post(['message' => ['token' => $device->token, ...$message]]);
        } catch (ConnectionException) {
            // FCM might have accepted the message before the connection dropped.
            Log::warning('FCM delivery unknown', ['session' => $device->personal_access_token_id]);

            return false;
        }
        if ($response->successful()) {
            return true;
        }

        $details = collect($response->json('error.details', []));
        $code = $details->pluck('errorCode')->filter()->first() ?? $response->json('error.status');
        $invalidToken = $code === 'INVALID_ARGUMENT' && ($details->contains(
            fn ($detail) => in_array('message.token', data_get($detail, 'fieldViolations.*.field', []), true)
        ) || str_contains((string) $response->json('error.message'), 'not a valid FCM registration token'));
        if ($code === 'UNREGISTERED' || $invalidToken) {
            DB::table('fcm_tokens')->where('personal_access_token_id', $device->personal_access_token_id)
                ->where('token', $device->token)->delete();

            return false;
        }

        $retry = $allowRetry && in_array($response->status(), [429, 503], true)
            && in_array($code, ['QUOTA_EXCEEDED', 'RESOURCE_EXHAUSTED', 'UNAVAILABLE'], true);
        Log::warning('FCM device rejected', ['session' => $device->personal_access_token_id, 'status' => $response->status(),
            'code' => $code, 'retry' => $retry]);
        if ($retry) {
            $header = $response->header('Retry-After');
            $delay = is_numeric($header) ? (int) $header : (int) strtotime((string) $header) - time();
            if ($delay <= 600) {
                rescue(fn () => Bus::dispatch((new RetryRejectedPush($user->id, $device->personal_access_token_id,
                    hash('sha256', $device->token), $sessionName, $message))
                    ->delay(now()->addSeconds(max(60, $delay) + random_int(0, 10)))));
            }
        }

        return false;
    }
}
