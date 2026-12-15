<?php

namespace Database\Factories;

use App\Models\Category;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

class OwnerBookingRequestFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'place_id' => function (): int {
                $org = Organization::create(['name' => 'Factory organization', 'slug' => (string) Str::uuid()]);
                $category = Category::create(['name' => 'Fitness', 'slug' => (string) Str::uuid()]);

                return Place::create(['organization_id' => $org->id, 'category_id' => $category->id, 'name' => 'Factory venue', 'slug' => (string) Str::uuid(), 'address' => 'Riyadh', 'booking_type' => 'packages', 'status' => 'published'])->id;
            },
            'type' => 'package',
            'package_id' => fn (array $attributes) => Package::create(['place_id' => $attributes['place_id'], 'name' => 'Monthly pass', 'price_riyal' => 200, 'benefit_type' => 'period_access', 'validity_days' => 30])->id,
            'quoted_price_riyal' => 200, 'idempotency_key' => (string) Str::uuid(), 'payload_hash' => hash('sha256', Str::random(32)),
            'status' => 'pending', 'expires_at' => now()->addDay(),
        ];
    }
}
