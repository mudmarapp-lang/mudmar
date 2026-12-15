<?php

namespace Database\Factories;

use App\Models\Organization;
use App\Models\OrganizationRole;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<OrganizationRole> */
class OrganizationRoleFactory extends Factory
{
    public function definition(): array
    {
        return [
            'organization_id' => fn () => Organization::create(['name' => 'Role organization', 'slug' => fake()->unique()->slug()])->id,
            'name' => fake()->unique()->words(3, true),
            'permissions' => ['places.view'],
        ];
    }
}
