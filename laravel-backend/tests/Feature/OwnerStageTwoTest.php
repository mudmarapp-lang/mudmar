<?php

namespace Tests\Feature;

use App\Models\Amenity;
use App\Models\Category;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Models\OrganizationUser;
use App\Models\Place;
use App\Models\PlaceImage;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class OwnerStageTwoTest extends TestCase
{
    use RefreshDatabase;

    private Organization $organization;

    private Place $place;

    private User $owner;

    protected function setUp(): void
    {
        parent::setUp();
        $this->organization = Organization::create(['name' => 'Owner business', 'slug' => 'owner-business', 'is_active' => true]);
        $this->owner = User::factory()->create();
        OrganizationUser::create(['organization_id' => $this->organization->id, 'user_id' => $this->owner->id, 'role' => 'owner', 'access_scope' => 'all', 'is_active' => true]);
        $category = Category::create(['name' => 'Padel', 'slug' => 'padel-stage-two', 'is_active' => true]);
        $this->place = Place::create(['organization_id' => $this->organization->id, 'category_id' => $category->id, 'name' => 'First court', 'slug' => 'first-stage-two', 'city' => 'Riyadh', 'address' => 'Street 1', 'status' => 'draft']);
        $this->actingAs($this->owner, 'sanctum');
    }

    private function url(string $suffix = ''): string
    {
        return '/api/v1/owner/organizations/'.$this->organization->id.'/places/'.$this->place->id.$suffix;
    }

    public function test_organization_creation_is_authorized_atomic_and_idempotent(): void
    {
        $payload = ['name' => 'Second business', 'contact_email' => 'business@example.test', 'idempotency_key' => (string) Str::uuid()];
        $id = $this->postJson('/api/v1/owner/organizations', $payload)->assertCreated()->json('id');
        $this->postJson('/api/v1/owner/organizations', $payload)->assertOk()->assertJsonPath('id', $id);
        $this->postJson('/api/v1/owner/organizations', array_replace($payload, ['name' => 'Different']))->assertConflict();
        $this->assertDatabaseCount('organizations', 2);
        $member = OrganizationUser::where('organization_id', $id)->sole();
        $this->assertSame('owner', $member->role);
        $this->assertSame('all', $member->access_scope);
        $this->assertSame(1, $member->roles()->count());
        $this->getJson('/api/v1/owner/organizations/'.$id.'/access')->assertOk()->assertJsonPath('can_create_organization', true);
        $customer = User::factory()->create();
        $this->actingAs($customer, 'sanctum')->postJson('/api/v1/owner/organizations', $payload)->assertForbidden();
        $this->getJson('/api/v1/owner/organizations/'.$id)->assertForbidden();
    }

    public function test_business_and_billing_data_have_separate_permissions_and_are_not_in_lists(): void
    {
        $orgUrl = '/api/v1/owner/organizations/'.$this->organization->id;
        $this->patchJson($orgUrl, ['name' => 'Renamed business', 'contact_phone' => '0551234567'])->assertOk()->assertJsonPath('name', 'Renamed business');
        $billing = ['legal_name' => 'Registered business', 'billing_address' => 'Riyadh', 'tax_number' => '123456789012345'];
        $this->putJson($orgUrl.'/billing', $billing)->assertOk()->assertJsonPath('legal_name', 'Registered business');
        $this->getJson($orgUrl.'/billing')->assertOk()->assertJsonPath('tax_number', $billing['tax_number']);
        $this->getJson('/api/v1/owner/organizations')->assertOk()->assertJsonMissingPath('data.0.billing_profile')->assertJsonMissingPath('data.0.creation_key');
        $this->patchJson($orgUrl, ['name' => 'Bad', 'is_active' => false])->assertUnprocessable();
        $staff = User::factory()->create();
        $role = OrganizationRole::factory()->create(['organization_id' => $this->organization->id, 'permissions' => ['billing.view', 'billing.manage', 'organizations.manage']]);
        $member = OrganizationUser::create(['organization_id' => $this->organization->id, 'user_id' => $staff->id, 'role' => 'staff', 'access_scope' => 'specific', 'is_active' => true]);
        $member->roles()->attach($role->id, ['organization_id' => $this->organization->id]);
        $this->actingAs($staff, 'sanctum')->getJson($orgUrl.'/billing')->assertForbidden();
        $this->putJson($orgUrl.'/billing', $billing)->assertForbidden();
        $this->patchJson($orgUrl, ['name' => 'Denied'])->assertForbidden();
        $this->postJson('/api/v1/owner/organizations', ['name' => 'Denied', 'idempotency_key' => (string) Str::uuid()])->assertForbidden();
    }

    public function test_reference_search_and_amenity_deltas_preserve_unloaded_assignments(): void
    {
        $first = Amenity::create(['name' => 'Parking', 'name_en' => 'Parking', 'slug' => 'parking-stage-two']);
        $second = Amenity::create(['name' => 'Shower', 'name_en' => 'Shower', 'slug' => 'shower-stage-two']);
        $third = Amenity::create(['name' => 'Water', 'name_en' => 'Water', 'slug' => 'water-stage-two']);
        $this->place->amenities()->attach([$second->id, $third->id]);
        $this->getJson($this->url('/amenity-options?per_page=1'))->assertOk()->assertJsonPath('total', 3)->assertJsonPath('data.0.selected', false);
        $this->getJson($this->url('/amenity-options?search=Shower&per_page=1'))->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.selected', true);
        $this->getJson('/api/v1/amenities?search=Parking&per_page=1')->assertOk()->assertJsonPath('total', 1);
        $this->getJson('/api/v1/categories?search=Padel&per_page=1')->assertOk()->assertJsonPath('total', 1);
        $this->patchJson($this->url(), ['amenity_add_ids' => [$first->id], 'amenity_remove_ids' => [$second->id], 'expected_version' => 1])->assertOk()->assertJsonPath('content_version', 2);
        $this->assertSame([$first->id, $third->id], $this->place->amenities()->orderBy('amenities.id')->pluck('amenities.id')->all());
        $this->patchJson($this->url(), ['amenity_ids' => [], 'amenity_add_ids' => [$second->id]])->assertUnprocessable();
        $this->getJson($this->url('/amenity-options?per_page=101'))->assertUnprocessable();
    }

    public function test_conflicting_place_edits_fail_before_mutating_content_or_amenities(): void
    {
        $amenity = Amenity::create(['name' => 'Parking', 'slug' => 'conflict-parking']);
        $this->patchJson($this->url(), ['name' => 'Updated', 'expected_version' => 1])->assertOk()->assertJsonPath('content_version', 2);
        $this->patchJson($this->url(), ['name' => 'Stale', 'expected_version' => 1, 'amenity_add_ids' => [$amenity->id]])->assertConflict();
        $this->assertSame('Updated', $this->place->fresh()->name);
        $this->assertSame(0, $this->place->amenities()->count());
        $this->patchJson($this->url(), ['latitude' => 24.7, 'longitude' => 46.6, 'status' => 'published', 'expected_version' => 2])->assertOk()->assertJsonPath('status', 'published');
        $this->patchJson($this->url(), ['status' => 'archived', 'expected_version' => 3])->assertOk()->assertJsonPath('status', 'archived');
        $this->patchJson($this->url(), ['content_version' => 999])->assertUnprocessable();
    }

    public function test_hours_reject_overlaps_and_filter_one_weekday_before_pagination(): void
    {
        $this->postJson($this->url('/hours'), ['weekday' => 0, 'opens_at' => '09:00', 'closes_at' => '12:00'])->assertCreated();
        $this->postJson($this->url('/hours'), ['weekday' => 0, 'opens_at' => '11:00', 'closes_at' => '13:00'])->assertUnprocessable()->assertJsonValidationErrors('opens_at');
        $this->postJson($this->url('/hours'), ['weekday' => 0, 'opens_at' => '09:00', 'closes_at' => '12:00'])->assertUnprocessable();
        $this->postJson($this->url('/hours'), ['weekday' => 0, 'opens_at' => '12:00', 'closes_at' => '13:00'])->assertCreated();
        $this->postJson($this->url('/hours'), ['weekday' => 1, 'opens_at' => '09:00', 'closes_at' => '12:00'])->assertCreated();
        $this->getJson($this->url('/hours?weekday=0&per_page=1&page=2'))->assertOk()->assertJsonPath('total', 2)->assertJsonPath('data.0.opens_at', '12:00:00');
        $this->getJson($this->url('/hours?weekday=7'))->assertUnprocessable();
    }

    public function test_photo_moves_cross_page_boundaries_without_changing_the_cover(): void
    {
        $first = PlaceImage::create(['place_id' => $this->place->id, 'path' => 'places/first.png', 'sort_order' => 0, 'is_cover' => true]);
        $second = PlaceImage::create(['place_id' => $this->place->id, 'path' => 'places/second.png', 'sort_order' => 0, 'is_cover' => false]);
        $third = PlaceImage::create(['place_id' => $this->place->id, 'path' => 'places/third.png', 'sort_order' => 0, 'is_cover' => false]);
        $this->postJson($this->url('/images/'.$third->id.'/move'), ['direction' => 'up'])->assertNoContent();
        $this->getJson($this->url('/images?per_page=1&page=2'))->assertOk()->assertJsonPath('data.0.id', $third->id);
        $this->assertTrue($first->fresh()->is_cover);
        $this->assertFalse($third->fresh()->is_cover);
        $this->postJson($this->url('/images/'.$second->id.'/move'), ['direction' => 'sideways'])->assertUnprocessable();
        $this->postJson($this->url('/images/999999/move'), ['direction' => 'up'])->assertNotFound();
    }
}
