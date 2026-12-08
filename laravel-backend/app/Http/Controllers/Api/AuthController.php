<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $request->merge(['email' => Str::lower(trim((string) $request->input('email')))]);
        $data = $request->validate(['name' => 'required|string|max:255', 'email' => 'required|email|max:255|unique:users,email', 'phone' => 'nullable|string|max:30|unique:users,phone', 'password' => ['required', 'confirmed', Password::min(12)->mixedCase()->numbers()]]);
        $user = User::create($data);

        return response()->json($this->challenge($user), 201);
    }

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => 'required|email', 'password' => 'required|string']);
        $user = User::where('email', Str::lower(trim($data['email'])))->first();
        if (! $user || ! $user->is_active || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['email' => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.']);
        }

        return response()->json($user->email_verified_at ? $this->session($user) : $this->challenge($user));
    }

    public function verify(Request $request): JsonResponse
    {
        $data = $request->validate(['challenge' => 'required|string|size:64', 'code' => 'required|digits:6']);
        $key = 'email-verification:'.hash('sha256', $data['challenge']);

        return Cache::lock($key.':lock', 10)->block(3, function () use ($key, $data): JsonResponse {
            $pending = Cache::get($key);
            if (! $pending || $pending['expires_at'] <= now()->timestamp || $pending['attempts'] >= 5) {
                throw ValidationException::withMessages(['code' => 'انتهت صلاحية الرمز. اطلب رمزًا جديدًا.']);
            }
            if (! Hash::check($data['code'], $pending['hash'])) {
                $pending['attempts']++;
                Cache::put($key, $pending, now()->addSeconds(max(1, $pending['expires_at'] - now()->timestamp)));
                throw ValidationException::withMessages(['code' => 'رمز التحقق غير صحيح.']);
            }

            return DB::transaction(function () use ($pending, $key): JsonResponse {
                $user = User::lockForUpdate()->findOrFail($pending['user_id']);
                abort_unless($user->is_active && ! $user->email_verified_at && $user->email === $pending['email'], 422);
                $user->forceFill(['email_verified_at' => now()])->save();
                $result = $this->session($user);
                Cache::forget($key);

                return response()->json($result);
            });
        });
    }

    public function resend(Request $request): JsonResponse
    {
        $data = $request->validate(['challenge' => 'required|string|size:64', 'email' => 'sometimes|required|email|max:255']);
        $key = 'email-verification:'.hash('sha256', $data['challenge']);

        return Cache::lock($key.':lock', 10)->block(3, function () use ($key, $data, $request): JsonResponse {
            $pending = Cache::get($key);
            if (! $pending) {
                throw ValidationException::withMessages(['email' => 'انتهت جلسة التحقق. سجّل الدخول مرة أخرى.']);
            }
            abort_if(now()->timestamp < $pending['sent_at'] + 30, 429, 'انتظر ٣٠ ثانية قبل إعادة الإرسال.');
            $user = User::findOrFail($pending['user_id']);
            abort_unless($user->is_active && ! $user->email_verified_at && $user->email === $pending['email'], 422);
            if (isset($data['email'])) {
                $request->merge(['email' => Str::lower(trim($data['email']))]);
                $updated = $request->validate(['email' => ['required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user->id)]]);
                $user->update($updated);
            }
            $result = $this->challenge($user);
            Cache::forget($key);

            return response()->json($result);
        });
    }

    /** @return array{verification_required: bool, challenge: string, email: string, resend_after: int} */
    private function challenge(User $user): array
    {
        $challenge = Str::random(64);
        $code = app()->environment('local') ? '111111' : (string) random_int(100000, 999999);
        Cache::put('email-verification:'.hash('sha256', $challenge), [
            'user_id' => $user->id, 'email' => $user->email, 'hash' => Hash::make($code),
            'attempts' => 0, 'sent_at' => now()->timestamp, 'expires_at' => now()->addMinutes(10)->timestamp,
        ], now()->addMinutes(10));
        if (! app()->environment('local')) {
            Mail::raw("رمز التحقق لحساب مضمار: {$code}\nصالح لمدة ١٠ دقائق.", function ($message) use ($user): void {
                $message->to($user->email)->subject('رمز التحقق — مضمار');
            });
        }

        return ['verification_required' => true, 'challenge' => $challenge, 'email' => $user->email, 'resend_after' => 30];
    }

    /** @return array{user: User, token: string} */
    private function session(User $user): array
    {
        return ['user' => $user, 'token' => $user->createToken('customer', ['customer'])->plainTextToken];
    }

    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->noContent();
    }
}
