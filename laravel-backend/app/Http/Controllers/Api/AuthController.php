<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Mail\LoginCode;
use App\Models\User;
use App\Services\SmsOtpSender;
use App\Services\StoreReviewer;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

use function Illuminate\Support\defer;

class AuthController extends Controller
{
    private function phone(Request $request): string
    {
        $data = $request->validate(['phone' => ['required', 'string', 'regex:/^0?5[0-9]{8}$/D']]);

        return '0'.ltrim($data['phone'], '0');
    }

    public function register(Request $request): JsonResponse
    {
        $phone = $this->phone($request);
        $data = $request->validate(['name' => 'required|string|max:255']);
        if (User::where('phone', $phone)->orWhere('phone', substr($phone, 1))->orWhere('phone', '+966'.substr($phone, 1))->exists()) {
            throw ValidationException::withMessages(['phone' => 'رقم الجوال مسجّل بالفعل. سجّل الدخول.']);
        }

        return response()->json($this->challenge(['phone' => $phone, 'name' => trim($data['name']), 'user_id' => null]), 201);
    }

    public function login(Request $request): JsonResponse
    {
        $phone = $this->phone($request);
        $user = User::where('phone', $phone)->orWhere('phone', substr($phone, 1))->orWhere('phone', '+966'.substr($phone, 1))->first();
        if (! $user || ! $user->is_active) {
            throw ValidationException::withMessages(['phone' => 'تعذّر تسجيل الدخول بهذا الرقم.']);
        }

        return response()->json($this->challenge(['phone' => $phone, 'name' => $user->name, 'user_id' => $user->id], $user));
    }

    public function verify(Request $request): JsonResponse
    {
        $data = $request->validate(['challenge' => 'required|string|size:64', 'code' => 'required|digits:6']);
        $key = 'phone-verification:'.hash('sha256', $data['challenge']);

        return Cache::lock($key.':lock', 10)->block(3, function () use ($key, $data): JsonResponse {
            $pending = Cache::get($key);
            if (! $pending || $pending['expires_at'] <= now()->timestamp || $pending['attempts'] >= 5) {
                throw ValidationException::withMessages(['code' => 'انتهت صلاحية الرمز. اطلب رمزًا جديدًا.']);
            }
            if (! StoreReviewer::checkCode($pending, $data['code'])) {
                $pending['attempts']++;
                Cache::put($key, $pending, now()->addSeconds(max(1, $pending['expires_at'] - now()->timestamp)));
                throw ValidationException::withMessages(['code' => 'رمز التحقق غير صحيح.']);
            }

            return Cache::lock('phone-account:'.$pending['phone'], 10)->block(3, function () use ($pending, $key): JsonResponse {
                return DB::transaction(function () use ($pending, $key): JsonResponse {
                    if ($pending['user_id']) {
                        $user = User::lockForUpdate()->findOrFail($pending['user_id']);
                        abort_unless($user->is_active && '0'.preg_replace('/^(?:\+966|0)/', '', (string) $user->phone) === $pending['phone'], 422);
                    } else {
                        if (User::where('phone', $pending['phone'])->orWhere('phone', substr($pending['phone'], 1))->orWhere('phone', '+966'.substr($pending['phone'], 1))->exists()) {
                            Cache::forget($key);
                            throw ValidationException::withMessages(['phone' => 'رقم الجوال مسجّل بالفعل. سجّل الدخول.']);
                        }
                        $user = User::create(['name' => $pending['name'], 'phone' => $pending['phone']]);
                    }
                    $reviewHash = StoreReviewer::credential($user, $pending['phone']);
                    abort_unless(($pending['reviewer'] ?? false) === ($reviewHash !== null)
                        && ($reviewHash === null || hash_equals($reviewHash, $pending['hash'])), 422);
                    $user->forceFill(['phone_verified_at' => now()])->save();
                    $result = $this->session($user, $reviewHash !== null);
                    Cache::forget($key);

                    return response()->json($result);
                });
            });
        });
    }

    public function resend(Request $request): JsonResponse
    {
        $data = $request->validate(['challenge' => 'required|string|size:64']);
        $key = 'phone-verification:'.hash('sha256', $data['challenge']);

        return Cache::lock($key.':lock', 10)->block(3, function () use ($key): JsonResponse {
            $pending = Cache::get($key);
            if (! $pending || $pending['expires_at'] <= now()->timestamp) {
                throw ValidationException::withMessages(['phone' => 'انتهت جلسة التحقق. سجّل الدخول مرة أخرى.']);
            }
            abort_if(now()->timestamp < $pending['sent_at'] + 30, 429);
            if ($pending['user_id']) {
                $user = User::findOrFail($pending['user_id']);
                abort_unless($user->is_active && '0'.preg_replace('/^(?:\+966|0)/', '', (string) $user->phone) === $pending['phone'], 422);
            }
            $result = $this->challenge($pending, $user ?? null);
            Cache::forget($key);

            return response()->json($result);
        });
    }

    /** @param array{phone: string, name: string, user_id: int|null} $identity
     * @return array{verification_required: bool, challenge: string, phone: string, resend_after: int}
     */
    private function challenge(array $identity, ?User $user = null): array
    {
        return Cache::lock('phone-otp:'.$identity['phone'], 10)->block(3, function () use ($identity, $user): array {
            $cooldownKey = 'phone-otp-sent:'.$identity['phone'];
            abort_if(Cache::has($cooldownKey), 429);
            $challenge = Str::random(64);
            $reviewHash = StoreReviewer::credential($user, $identity['phone']);
            if ($reviewHash === null) {
                $code = app()->environment('local') && config('sms.default') === 'local' ? '111111' : (string) random_int(100000, 999999);
                app(SmsOtpSender::class)->send($identity['phone'], $code);
            }
            Cache::put('phone-verification:'.hash('sha256', $challenge), [
                'user_id' => $identity['user_id'], 'phone' => $identity['phone'], 'name' => $identity['name'],
                'reviewer' => $reviewHash !== null,
                'hash' => $reviewHash ?? Hash::make($code), 'attempts' => 0, 'sent_at' => now()->timestamp,
                'expires_at' => now()->addMinutes(10)->timestamp,
            ], now()->addMinutes(10));
            Cache::put($cooldownKey, true, now()->addSeconds(30));

            if ($reviewHash === null && $user?->email_verified_at && filled($user->email)) {
                defer(function () use ($user, $code): void {
                    try {
                        Mail::to($user->email)->send(new LoginCode($code));
                    } catch (\Throwable) {
                        Log::warning('Login email delivery failed.', ['user_id' => $user->id]);
                    }
                });
            }

            return ['verification_required' => true, 'challenge' => $challenge, 'phone' => $identity['phone'], 'resend_after' => 30];
        });
    }

    /** @return array{user: User, token: string} */
    private function session(User $user, bool $reviewer): array
    {
        return ['user' => $user, 'token' => $user->createToken($reviewer ? StoreReviewer::TOKEN : 'customer', ['customer'])->plainTextToken];
    }

    public function updateFcmToken(Request $request): Response
    {
        $session = $request->user()->currentAccessToken();
        $owner = $request->is('api/v1/owner/*');
        abort_unless($session?->can($owner ? 'owner' : 'customer') && $session->getKey() && (! $owner || $session->name === 'owner-app'), 403);
        $token = $request->validate(['fcm_token' => 'required|string|ascii|max:2048'])['fcm_token'];

        DB::transaction(function () use ($session, $token) {
            abort_unless($session->newQuery()->lockForUpdate()->find($session->getKey()), 401);
            DB::table('fcm_tokens')->where('token', $token)->delete();
            DB::table('fcm_tokens')->updateOrInsert(
                ['personal_access_token_id' => $session->getKey()],
                ['token' => $token, 'updated_at' => now()],
            );
        });

        return response()->noContent();
    }

    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->noContent();
    }
}
