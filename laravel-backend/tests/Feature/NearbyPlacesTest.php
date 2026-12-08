<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Organization;
use App\Models\Place;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class NearbyPlacesTest extends TestCase
{
    use RefreshDatabase;

    public function test_nearby_places_are_filtered_and_sorted_by_distance(): void
    {
        $organization = Organization::create(['name' => 'Nearby test', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Gym', 'slug' => (string) Str::uuid()]);
        $makePlace = fn (string $name, ?float $latitude, string $status = 'published') => Place::create([
            'organization_id' => $organization->id, 'category_id' => $category->id,
            'name' => $name, 'slug' => (string) Str::uuid(), 'address' => 'Test address',
            'booking_type' => 'packages', 'status' => $status,
            'latitude' => $latitude, 'longitude' => $latitude === null ? null : 46.6,
        ]);
        $far = $makePlace('Far', 25.8);
        $near = $makePlace('Near', 24.8);
        $middle = $makePlace('Middle', 24.81);
        $missing = $makePlace('No coordinates', null);
        $makePlace('Draft', 24.8, 'draft');
        $response = $this->getJson('/api/v1/places?latitude=24.8&longitude=46.6&radius_km=5')->assertOk();
        $this->assertSame([$near->id, $middle->id], array_column($response->json('data'), 'id'));
        $this->assertEqualsWithDelta(0, $response->json('data.0.distance_km'), 0.001);
        $this->assertEqualsWithDelta(1.112, $response->json('data.1.distance_km'), 0.01);
        $this->getJson('/api/v1/places?latitude=0&longitude=0&radius_km=5')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/places')->assertOk()->assertJsonCount(4, 'data');
        $this->getJson('/api/v1/places?latitude=24.8&longitude=46.6')->assertOk()->assertJsonCount(3, 'data');
    }

    public function test_coordinate_pairs_ranges_and_radius_are_validated(): void
    {
        foreach (['latitude=24.8', 'longitude=46.6', 'latitude=91&longitude=0', 'latitude=0&longitude=181', 'radius_km=10', 'latitude=0&longitude=0&radius_km=-1', 'latitude=0&longitude=0&radius_km=201'] as $query) {
            $this->getJson('/api/v1/places?'.$query)->assertUnprocessable();
        }
        $this->getJson('/api/v1/places?latitude=0&longitude=0&radius_km=1')->assertOk();
    }
}
