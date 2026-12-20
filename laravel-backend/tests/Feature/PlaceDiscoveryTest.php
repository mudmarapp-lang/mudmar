<?php

namespace Tests\Feature;

use App\Filament\Resources\PlaceResource;
use App\Filament\Resources\PlaceResource\Pages\EditPlace;
use App\Models\Category;
use App\Models\Organization;
use App\Models\Place;
use App\Models\User;
use Database\Seeders\CategoryDescriptionsSeeder;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class PlaceDiscoveryTest extends TestCase
{
    use RefreshDatabase;

    private function place(array $attributes = []): Place
    {
        $organization = Organization::create(['name' => 'Discovery test', 'slug' => 'discovery-org-'.Organization::count()]);
        $category = Category::firstOrCreate(['slug' => 'gym'], ['name' => 'أندية رياضية']);

        return Place::create(array_merge([
            'organization_id' => $organization->id, 'category_id' => $category->id,
            'name' => 'Discovery place', 'slug' => 'discovery-place-'.Place::withTrashed()->count(),
            'address' => 'Test', 'status' => 'published', 'latitude' => 24.8, 'longitude' => 46.6,
        ], $attributes));
    }

    public function test_opening_a_place_increments_visits_but_catalog_and_detail_reads_do_not(): void
    {
        $place = $this->place();
        $this->getJson('/api/v1/places')->assertOk()->assertJsonPath('data.0.visit_count', 0);
        $this->getJson('/api/v1/places/'.$place->id)->assertOk()->assertJsonPath('visit_count', 0);
        $this->postJson('/api/v1/places/'.$place->id.'/visits')->assertOk()->assertJsonPath('visit_count', 1);
        $this->postJson('/api/v1/places/'.$place->id.'/visits')->assertOk()->assertJsonPath('visit_count', 2);
        $this->assertDatabaseHas('places', ['id' => $place->id, 'visit_count' => 2]);
    }

    public function test_non_public_places_cannot_receive_visits(): void
    {
        $draft = $this->place(['status' => 'draft']);
        $inactive = $this->place();
        $inactive->organization->update(['is_active' => false]);
        $deleted = $this->place();
        $deleted->delete();
        foreach ([$draft, $inactive, $deleted] as $place) {
            $this->postJson('/api/v1/places/'.$place->id.'/visits')->assertNotFound();
            $this->assertDatabaseHas('places', ['id' => $place->id, 'visit_count' => 0]);
        }
    }

    public function test_most_visited_is_ranked_before_pagination_and_recommendations_follow_admin_flag(): void
    {
        $low = $this->place(['visit_count' => 2]);
        $high = $this->place(['visit_count' => 12, 'is_recommended' => true]);
        $middle = $this->place(['visit_count' => 5]);
        $this->getJson('/api/v1/places?sort=visits&per_page=2')
            ->assertOk()->assertJsonPath('data.0.id', $high->id)->assertJsonPath('data.1.id', $middle->id)->assertJsonPath('total', 3);
        $this->getJson('/api/v1/places?sort=visits&per_page=2&page=2')
            ->assertOk()->assertJsonPath('data.0.id', $low->id);
        $this->getJson('/api/v1/places?recommended=1')
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $high->id)->assertJsonPath('data.0.is_recommended', true);
        $high->update(['is_recommended' => false]);
        $this->getJson('/api/v1/places?recommended=1')->assertOk()->assertJsonPath('total', 0);
        $this->getJson('/api/v1/places?sort=relevance')->assertUnprocessable()->assertJsonValidationErrors('sort');
    }

    public function test_search_radius_filters_around_the_selected_center(): void
    {
        $near = $this->place();
        $far = $this->place(['latitude' => 24.9]);
        $url = '/api/v1/places?latitude=24.8&longitude=46.6&radius_km=5&sort=distance';
        $this->getJson($url)->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.id', $near->id);
        $this->getJson(str_replace('radius_km=5', 'radius_km=25', $url))
            ->assertOk()->assertJsonPath('total', 2)->assertJsonPath('data.1.id', $far->id);
    }

    public function test_category_descriptions_are_seeded_exposed_and_preserve_admin_edits(): void
    {
        $this->seed(CategoryDescriptionsSeeder::class);
        $this->getJson('/api/v1/categories')->assertOk()->assertJsonCount(8, 'data');
        $gym = Category::where('slug', 'gym')->firstOrFail();
        $this->assertSame('لياقة، أجهزة وحصص جماعية', $gym->description);
        $gym->update(['description' => 'وصف خاص من الإدارة']);
        $this->seed(CategoryDescriptionsSeeder::class);
        $this->getJson('/api/v1/categories', ['Accept-Language' => 'ar'])->assertOk()->assertJsonPath('data.0.description', 'وصف خاص من الإدارة');
        $this->assertDatabaseCount('categories', 8);
    }

    public function test_only_platform_admin_can_manage_recommendations(): void
    {
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $place = $this->place();
        $member = User::factory()->create();
        $this->actingAs($member)->get(PlaceResource::getUrl('edit', ['record' => $place]))->assertForbidden();
        $admin = User::factory()->create();
        $admin->forceFill(['is_admin' => true])->save();
        $this->actingAs($admin);
        Livewire::test(EditPlace::class, ['record' => $place->getRouteKey()])
            ->fillForm(['is_recommended' => true])->call('save')->assertHasNoFormErrors();
        $this->assertDatabaseHas('places', ['id' => $place->id, 'is_recommended' => true]);
    }
}
