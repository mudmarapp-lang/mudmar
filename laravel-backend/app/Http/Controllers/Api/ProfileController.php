<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Mail\EmailChangeCode;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\ValidationException;

class ProfileController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'user' => $user,
            'favorites_count' => $user->favorites()->whereHas('place', fn ($query) => $query->where('status', 'published')->whereHas('organization', fn ($organization) => $organization->where('is_active', true)))->count(),
            'bookings_count' => $user->bookings()->count(),
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => 'required|string|max:255',
            'phone' => ['sometimes', Rule::in([(string) $user->phone])],
            'email' => 'prohibited',
        ]);
        $user->update(['name' => $data['name']]);

        return response()->json($user);
    }

    public function requestEmailChange(Request $request): JsonResponse
    {
        $request->validate(['email' => 'required|string|max:255']);
        $request->merge(['email' => mb_strtolower(trim((string) $request->input('email')))]);
        $data = $request->validate(['email' => ['required', 'email', 'max:255', Rule::unique('users', 'email')]]);
        $key = 'email-change:'.$request->user()->id;

        return Cache::lock($key.':lock', 10)->block(3, function () use ($key, $data): JsonResponse {
            abort_if(Cache::has($key.':sent'), 429);
            $code = (string) random_int(100000, 999999);
            Mail::to($data['email'])->send(new EmailChangeCode($code));
            Cache::put($key, [
                'email' => $data['email'], 'hash' => Hash::make($code), 'attempts' => 0,
                'expires_at' => now()->addMinutes(10)->timestamp,
            ], now()->addMinutes(10));
            Cache::put($key.':sent', true, now()->addSeconds(30));

            return response()->json(['email' => $data['email'], 'resend_after' => 30]);
        });
    }

    public function verifyEmailChange(Request $request): JsonResponse
    {
        $data = $request->validate(['code' => 'required|digits:6']);
        $key = 'email-change:'.$request->user()->id;

        return Cache::lock($key.':lock', 10)->block(3, function () use ($request, $key, $data): JsonResponse {
            $pending = Cache::get($key);
            if (! $pending || $pending['expires_at'] <= now()->timestamp || $pending['attempts'] >= 5) {
                throw ValidationException::withMessages(['code' => 'انتهت صلاحية الرمز. اطلب رمزًا جديدًا.']);
            }
            if (! Hash::check($data['code'], $pending['hash'])) {
                $pending['attempts']++;
                Cache::put($key, $pending, now()->addSeconds(max(1, $pending['expires_at'] - now()->timestamp)));
                throw ValidationException::withMessages(['code' => 'رمز التحقق غير صحيح.']);
            }

            return Cache::lock('email-account:'.hash('sha256', $pending['email']), 10)->block(3, function () use ($request, $key, $pending): JsonResponse {
                validator(['email' => $pending['email']], ['email' => Rule::unique('users', 'email')])->validate();
                $user = $request->user();
                $user->forceFill(['email' => $pending['email'], 'email_verified_at' => now()])->save();
                Cache::forget($key);

                return response()->json($user);
            });
        });
    }

    public function preferences(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email_notifications' => 'required|boolean',
            'app_notifications' => 'required|boolean',
        ]);
        $request->user()->forceFill($data)->save();

        return response()->json($request->user());
    }

    public function password(Request $request): Response
    {
        $data = $request->validate([
            'current_password' => 'required|string|current_password:sanctum',
            'password' => ['required', 'confirmed', Password::min(8)->mixedCase()->numbers()],
        ]);
        DB::transaction(function () use ($request, $data): void {
            $request->user()->update(['password' => $data['password']]);
            $request->user()->tokens()->delete();
        });

        return response()->noContent();
    }
}
