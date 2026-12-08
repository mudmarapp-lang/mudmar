<?php

namespace Tests\Feature;

use App\Models\Amenity;
use App\Models\Category;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use Database\Seeders\AmenitiesSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class MapFiltersTest extends TestCase
{
    use RefreshDatabase;

    public function test_filters_match_one_package_before_pagination_and_return_that_price(): void
    {
        $organization = Organization::create(['name' => 'Map', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Gym', 'slug' => (string) Str::uuid()]);
        $pool = Amenity::create(['name' => 'Pool', 'slug' => 'pool']);
        $women = Amenity::create(['name' => 'Women', 'slug' => 'women-section']);
        $ids = [];
        foreach (range(1, 3) as $index) {
            $place = Place::create(['organization_id' => $organization->id, 'category_id' => $category->id,
                'name' => 'Place '.$index, 'slug' => (string) Str::uuid(), 'address' => 'Test', 'district' => 'الياسمين',
                'status' => 'published', 'section' => 'women', 'rating_sum' => 9, 'total_reviews' => 2]);
            $ids[] = $place->id;
            $place->amenities()->attach([$pool->id, $women->id]);
            Package::create(['place_id' => $place->id, 'name' => 'Daily', 'price_riyal' => 20, 'benefit_type' => 'period_access', 'validity_days' => 1]);
            Package::create(['place_id' => $place->id, 'name' => 'Monthly', 'price_riyal' => $index === 3 ? 900 : 300, 'benefit_type' => 'period_access', 'validity_days' => 30]);
        }
        $url = '/api/v1/places?amenities[]=pool&section=women&min_rating=4&min_price=100&max_price=500&duration_days=30&per_page=1&sort=price&search='.urlencode('الياسمين');
        $first = $this->getJson($url)->assertOk()->assertJsonPath('total', 2)
            ->assertJsonPath('data.0.id', $ids[0])->assertJsonPath('data.0.packages.0.price_riyal', 300);
        $this->getJson($first->json('next_page_url'))->assertOk()->assertJsonPath('data.0.id', $ids[1])->assertJsonPath('total', 2);
        $this->getJson('/api/v1/places?duration_days=30&max_price=50')->assertOk()->assertJsonPath('total', 0);
        $this->getJson('/api/v1/places?amenities[]=missing')->assertOk()->assertJsonPath('total', 0);
    }

    public function test_seeded_amenities_fit_one_bounded_page_and_seeding_is_repeatable(): void
    {
        $this->seed(AmenitiesSeeder::class);
        $this->seed(AmenitiesSeeder::class);
        $response = $this->getJson('/api/v1/amenities')->assertOk()->assertJsonCount(20, 'data');
        $this->assertSame(Amenity::orderBy('id')->pluck('slug')->all(), array_column($response->json('data'), 'slug'));
        $this->assertContains('accessible', array_column($response->json('data'), 'slug'));
        $this->assertContains('women-section', array_column($response->json('data'), 'slug'));
        $response->assertJsonPath('next_page_url', null)->assertJsonPath('per_page', 100)->assertJsonPath('total', 20);
        $amenity = Amenity::where('slug', 'pool')->firstOrFail();
        $amenity->update(['name' => 'Custom pool']);
        $this->seed(AmenitiesSeeder::class);
        $this->assertSame('Custom pool', $amenity->fresh()->name);
    }

    public function test_place_section_is_filtered_from_the_column_before_pagination(): void
    {
        $organization = Organization::create(['name' => 'Sections', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Gym', 'slug' => (string) Str::uuid()]);
        foreach (['men', 'women', 'both', 'women'] as $index => $section) {
            Place::create(['organization_id' => $organization->id, 'category_id' => $category->id,
                'name' => 'Place '.$index, 'slug' => (string) Str::uuid(), 'address' => 'Test',
                'status' => 'published', 'section' => $section]);
        }
        foreach (['men' => 1, 'women' => 2, 'both' => 1] as $section => $total) {
            $first = $this->getJson('/api/v1/places?section='.$section.'&per_page=1')->assertOk()
                ->assertJsonPath('total', $total)->assertJsonPath('data.0.section', $section);
            if ($total > 1) {
                $this->getJson($first->json('next_page_url'))->assertOk()->assertJsonPath('data.0.section', $section);
            }
        }
        $this->getJson('/api/v1/places')->assertOk()->assertJsonPath('total', 4);
    }

    public function test_24_hour_filter_requires_every_day_and_validates_filter_values(): void
    {
        $organization = Organization::create(['name' => 'Map', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Gym', 'slug' => (string) Str::uuid()]);
        $place = Place::create(['organization_id' => $organization->id, 'category_id' => $category->id,
            'name' => 'Always open', 'slug' => (string) Str::uuid(), 'address' => 'Test', 'status' => 'published']);
        foreach (range(0, 5) as $day) {
            $place->openingHours()->create(['weekday' => $day, 'opens_at' => '00:00', 'closes_at' => '23:59:59']);
        }
        $this->getJson('/api/v1/places?open_24_hours=1')->assertOk()->assertJsonPath('total', 0);
        $place->openingHours()->create(['weekday' => 6, 'opens_at' => '00:00', 'closes_at' => '23:59:59']);
        $this->getJson('/api/v1/places?open_24_hours=1')->assertOk()->assertJsonPath('total', 1);
        foreach (['min_rating=6', 'min_price=-1', 'min_price=500&max_price=100', 'duration_days=2', 'section=invalid', 'amenities=pool'] as $query) {
            $this->getJson('/api/v1/places?'.$query)->assertUnprocessable();
        }
    }
}
