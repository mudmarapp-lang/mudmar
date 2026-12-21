<?php

namespace App\Services;

use App\Models\Place;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Validation\ValidationException;

final class StoreReviewer
{
    public const TOKEN = 'store-review';

    public const ORGANIZATION = 'mudmar-demo';

    public static function credential(?User $user, string $phone): ?string
    {
        $record = DB::table('store_reviewers')->where('phone', $phone)
            ->when($user, fn ($query) => $query->orWhere('user_id', $user->id))->first();
        if (! $record) {
            return null;
        }

        abort_unless($user && $record->user_id === $user->id && $record->phone === $phone
            && $user->phone === $phone && $user->is_active && ! $user->is_admin
            && ! $user->email && ! $user->password && ! $user->organizations()->exists(), 403);

        return $record->code_hash;
    }

    public static function checkCode(array $pending, string $code): bool
    {
        if (! ($pending['reviewer'] ?? false)) {
            return Hash::check($code, $pending['hash']);
        }

        // Bound guesses across challenges and IP addresses for reusable codes.
        $key = 'store-review-attempts:'.$pending['user_id'];
        abort_if(RateLimiter::increment($key, 3600) > 15, 429);
        if (! Hash::check($code, $pending['hash'])) {
            return false;
        }
        RateLimiter::clear($key);

        return true;
    }

    /** Create new identities only. Never convert an existing customer. */
    public static function provision(string $store, string $phone, string $hash): void
    {
        if (! in_array($store, ['Google', 'Apple'], true) || ! preg_match('/^05[0-9]{8}$/D', $phone)
            || password_get_info($hash)['algoName'] !== 'bcrypt') {
            throw new \InvalidArgumentException('Invalid reviewer details.');
        }

        DB::transaction(function () use ($store, $phone, $hash) {
            if (User::whereIn('phone', [$phone, substr($phone, 1), '+966'.substr($phone, 1)])->exists()) {
                throw ValidationException::withMessages(['phone' => 'Phone already in use.']);
            }
            $user = User::create(['name' => $store.' Reviewer', 'phone' => $phone]);
            $user->forceFill(['phone_verified_at' => now()])->save();
            DB::table('store_reviewers')->insert([
                'user_id' => $user->id, 'phone' => $phone, 'store' => $store, 'code_hash' => $hash,
            ]);
            $places = Place::where('status', 'published')->whereHas('organization',
                fn ($q) => $q->where('slug', self::ORGANIZATION)->where('is_active', true))
                ->orderBy('booking_type')->orderBy('id')->limit(3)->get();
            foreach ($places as $place) {
                $user->favorites()->create(['place_id' => $place->id]);
            }
        });
    }
}
