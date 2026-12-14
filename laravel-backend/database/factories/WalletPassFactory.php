<?php

namespace Database\Factories;

use App\Models\WalletPass;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/** @extends Factory<WalletPass> */
class WalletPassFactory extends Factory
{
    public function definition(): array
    {
        return ['serial' => (string) Str::uuid(), 'apple_auth_token' => Str::random(64)];
    }
}
