<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Favorite;
use App\Models\Organization;
use App\Models\Place;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FavoriteTest extends TestCase
{
    use RefreshDatabase;

    public function test_favorites_persist_and_are_scoped_to_the_authenticated_customer(): void
    {
        $place = $this->place();
        $customer = User::factory()->create();
        $other = User::factory()->create();
        $url = '/api/v1/favorites/'.$place->id;
        $this->getJson($url)->assertUnauthorized();
        $this->putJson($url)->assertUnauthorized();
        $this->deleteJson($url)->assertUnauthorized();
        $this->actingAs($customer, 'sanctum')->getJson($url)->assertOk()->assertJsonPath('favorited', false);
        $this->putJson($url)->assertOk()->assertJsonPath('favorited', true);
        $this->putJson($url)->assertOk();
        $this->assertDatabaseCount('favorites', 1);
        $this->actingAs($other, 'sanctum')->getJson($url)->assertOk()->assertJsonPath('favorited', false);
        $this->deleteJson($url)->assertNoContent();
        $this->assertDatabaseCount('favorites', 1);
        $this->actingAs($customer, 'sanctum')->getJson($url)->assertOk()->assertJsonPath('favorited', true);
        $this->deleteJson($url)->assertNoContent();
        $this->deleteJson($url)->assertNoContent();
        $this->getJson($url)->assertOk()->assertJsonPath('favorited', false);
        $this->assertDatabaseCount('favorites', 0);
    }

    public function test_unpublished_deleted_and_missing_places_cannot_be_saved(): void
    {
        $place = $this->place();
        $this->actingAs(User::factory()->create(), 'sanctum');
        $place->update(['status' => 'draft']);
        $this->putJson('/api/v1/favorites/'.$place->id)->assertNotFound();
        $this->getJson('/api/v1/favorites/'.$place->id)->assertNotFound();
        $place->delete();
        $this->putJson('/api/v1/favorites/'.$place->id)->assertNotFound();
        $this->putJson('/api/v1/favorites/999999')->assertNotFound();
        $this->assertDatabaseCount('favorites', 0);
    }

    public function test_catalog_and_details_include_only_the_current_customers_favorite_status(): void
    {
        $place = $this->place();
        $second = $place->replicate();
        $second->slug = 'second-place';
        $second->save();
        $customer = User::factory()->create();
        Favorite::create(['user_id' => $customer->id, 'place_id' => $place->id]);
        $this->getJson('/api/v1/places?per_page=1')->assertOk()->assertJsonPath('data.0.favorited', false)->assertJsonPath('total', 2);
        $this->getJson('/api/v1/places/'.$place->id)->assertOk()->assertJsonPath('favorited', false);
        $token = $customer->createToken('catalog')->plainTextToken;
        $this->withToken($token)->getJson('/api/v1/places?per_page=1')->assertOk()->assertJsonPath('data.0.favorited', true)->assertJsonCount(1, 'data');
        $this->withToken($token)->getJson('/api/v1/places?per_page=1&page=2')->assertOk()->assertJsonPath('data.0.favorited', false)->assertJsonPath('current_page', 2);
        $this->withToken($token)->getJson('/api/v1/places/'.$place->id)->assertOk()->assertJsonPath('favorited', true);
        $this->actingAs(User::factory()->create(), 'sanctum')->getJson('/api/v1/places')->assertOk()->assertJsonPath('data.0.favorited', false);
    }

    public function test_favorites_filter_is_applied_before_pagination_and_kept_in_links(): void
    {
        $place = $this->place();
        $customer = User::factory()->create();
        $other = User::factory()->create();
        foreach (range(1, 3) as $index) {
            $saved = $place->replicate();
            $saved->slug = 'saved-'.$index;
            $saved->save();
            Favorite::create(['user_id' => $customer->id, 'place_id' => $saved->id]);
        }
        Favorite::create(['user_id' => $other->id, 'place_id' => $place->id]);
        $this->getJson('/api/v1/places?favorites_only=1')->assertUnauthorized();
        $page = $this->actingAs($customer, 'sanctum')->getJson('/api/v1/places?favorites_only=1&per_page=2')->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('total', 3);
        $this->assertStringContainsString('favorites_only=1', $page->json('next_page_url'));
        $this->getJson('/api/v1/places?favorites_only=1&per_page=2&page=2')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('total', 3);
        $this->getJson('/api/v1/profile')->assertOk()->assertJsonPath('favorites_count', 3);
    }

    private function place(): Place
    {
        $organization = Organization::create(['name' => 'Favorites', 'slug' => 'favorites']);
        $category = Category::create(['name' => 'Gym', 'slug' => 'gym']);

        return Place::create([
            'organization_id' => $organization->id, 'category_id' => $category->id,
            'name' => 'Saved place', 'slug' => 'saved-place', 'address' => 'Test', 'status' => 'published',
        ]);
    }
}
