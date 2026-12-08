<?php

namespace Tests\Feature;

use App\Models\Amenity;
use App\Models\Category;
use App\Models\Organization;
use App\Models\Place;
use Database\Seeders\AmenitiesSeeder;
use Database\Seeders\CategoryDescriptionsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class CatalogLocalizationTest extends TestCase
{
    use RefreshDatabase;

    public function test_categories_and_amenities_follow_the_request_language_with_arabic_fallback(): void
    {
        $category = Category::create(['slug' => 'gym', 'name' => 'أندية رياضية', 'name_en' => 'Sports clubs', 'description' => 'لياقة وحصص', 'description_en' => 'Fitness and classes']);
        $amenity = Amenity::create(['slug' => 'pool', 'name' => 'مسبح', 'name_en' => 'Swimming pool']);
        Category::create(['slug' => 'custom', 'name' => 'فئة خاصة', 'description' => 'وصف خاص', 'name_en' => '  ']);
        Amenity::create(['slug' => 'custom', 'name' => 'مرفق خاص']);

        $this->getJson('/api/v1/categories', ['Accept-Language' => 'en'])->assertOk()
            ->assertJsonPath('data.0.name', 'Sports clubs')->assertJsonPath('data.0.description', 'Fitness and classes')
            ->assertJsonPath('data.1.name', 'فئة خاصة')->assertJsonPath('data.1.description', 'وصف خاص');
        $this->getJson('/api/v1/amenities', ['Accept-Language' => 'en'])->assertOk()
            ->assertJsonPath('data.0.name', 'Swimming pool')->assertJsonPath('data.1.name', 'مرفق خاص');
        $this->getJson('/api/v1/categories', ['Accept-Language' => 'ar'])->assertOk()
            ->assertJsonPath('data.0.name', 'أندية رياضية')->assertJsonPath('data.0.description', 'لياقة وحصص');
        $this->getJson('/api/v1/amenities', ['Accept-Language' => 'ar'])->assertOk()->assertJsonPath('data.0.name', 'مسبح');
        $this->assertSame('أندية رياضية', $category->fresh()->name);
        $this->assertSame('مسبح', $amenity->fresh()->name);
    }

    public function test_nested_venue_taxonomy_is_localized_and_filters_keep_their_ids_and_slugs(): void
    {
        $category = Category::create(['slug' => 'gym', 'name' => 'أندية رياضية', 'name_en' => 'Sports clubs']);
        $amenity = Amenity::create(['slug' => 'pool', 'name' => 'مسبح', 'name_en' => 'Swimming pool']);
        $organization = Organization::create(['slug' => 'localization-org', 'name' => 'Test organization']);
        $place = Place::create(['organization_id' => $organization->id, 'category_id' => $category->id, 'slug' => 'localization-place', 'name' => 'النادي', 'address' => 'الرياض', 'status' => 'published']);
        $place->amenities()->attach($amenity);
        $this->getJson('/api/v1/places?category_id='.$category->id.'&amenities[]=pool', ['Accept-Language' => 'en'])
            ->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.id', $place->id)
            ->assertJsonPath('data.0.category.name', 'Sports clubs')->assertJsonPath('data.0.amenities.0.name', 'Swimming pool');
        $this->getJson('/api/v1/places/'.$place->id, ['Accept-Language' => 'en'])->assertOk()
            ->assertJsonPath('category.name', 'Sports clubs')->assertJsonPath('amenities.0.name', 'Swimming pool');
        $this->getJson('/api/v1/places/'.$place->id, ['Accept-Language' => 'ar'])->assertOk()
            ->assertJsonPath('category.name', 'أندية رياضية')->assertJsonPath('amenities.0.name', 'مسبح');
    }

    public function test_localized_taxonomy_lists_have_bounded_pagination_and_deterministic_order(): void
    {
        foreach (range(1, 3) as $index) {
            Category::create(['slug' => 'category-'.$index, 'name' => 'فئة '.$index, 'name_en' => 'Category '.$index]);
            Amenity::create(['slug' => 'amenity-'.$index, 'name' => 'مرفق '.$index, 'name_en' => 'Amenity '.$index]);
        }
        foreach (['categories' => 'Category', 'amenities' => 'Amenity'] as $endpoint => $label) {
            $first = $this->getJson('/api/v1/'.$endpoint.'?per_page=2', ['Accept-Language' => 'en'])
                ->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('total', 3)->assertJsonPath('data.0.name', $label.' 1');
            $this->assertStringContainsString('per_page=2', $first->json('next_page_url'));
            $this->getJson($first->json('next_page_url'), ['Accept-Language' => 'en'])->assertOk()
                ->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', $label.' 3')->assertJsonPath('next_page_url', null);
            foreach (['per_page=0', 'per_page=101', 'page=0'] as $invalid) {
                $this->getJson('/api/v1/'.$endpoint.'?'.$invalid)->assertUnprocessable();
            }
        }
    }

    public function test_migration_backfills_existing_rows_preserves_arabic_and_can_be_rolled_back(): void
    {
        $category = Category::create(['slug' => 'gym', 'name' => 'أندية رياضية', 'description' => 'وصف أصلي']);
        $amenity = Amenity::create(['slug' => 'pool', 'name' => 'مسبح']);
        $migration = require database_path('migrations/2026_12_09_022824_add_english_translations_to_categories_and_amenities.php');
        $migration->down();
        $this->assertFalse(Schema::hasColumn('categories', 'name_en'));
        $this->assertFalse(Schema::hasColumn('amenities', 'name_en'));
        $migration->up();
        $this->assertSame('Sports clubs', $category->fresh()->name_en);
        $this->assertSame('Swimming pool', $amenity->fresh()->name_en);
        $this->assertSame('أندية رياضية', $category->fresh()->name);
        $this->assertSame('وصف أصلي', $category->fresh()->description);
        $this->assertSame('مسبح', $amenity->fresh()->name);
    }

    public function test_seeders_fill_translations_without_overwriting_custom_translations(): void
    {
        $this->seed([CategoryDescriptionsSeeder::class, AmenitiesSeeder::class]);
        $this->assertSame(8, Category::whereNotNull('name_en')->whereNotNull('description_en')->count());
        $this->assertSame(20, Amenity::whereNotNull('name_en')->count());
        Category::where('slug', 'gym')->update(['name_en' => 'Custom club name']);
        Amenity::where('slug', 'pool')->update(['name_en' => 'Custom pool name']);
        $this->seed([CategoryDescriptionsSeeder::class, AmenitiesSeeder::class]);
        $this->assertSame('Custom club name', DB::table('categories')->where('slug', 'gym')->value('name_en'));
        $this->assertSame('Custom pool name', DB::table('amenities')->where('slug', 'pool')->value('name_en'));
    }
}
