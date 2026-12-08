<?php

namespace Tests\Feature;

use App\Models\Category;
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
