<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Models\OrganizationUser;
use App\Models\Package;
use App\Models\Place;
use App\Models\Resource;
use App\Models\Review;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Tests\TestCase;

class OwnerPlaceManagementTest extends TestCase
{
    use RefreshDatabase;

    private Organization $organization;

    private Place $place;

    private Place $otherPlace;

    private User $operator;

    protected function setUp(): void
    {
        parent::setUp();
        $this->organization = Organization::create(['name' => 'Management', 'slug' => 'management', 'is_active' => true]);
        $category = Category::create(['name' => 'Padel', 'slug' => 'management-padel']);
        $this->place = Place::create(['organization_id' => $this->organization->id, 'category_id' => $category->id, 'name' => 'Selected', 'slug' => 'selected', 'city' => 'Riyadh', 'address' => 'Riyadh', 'status' => 'published', 'booking_type' => 'both']);
        $this->otherPlace = $this->place->replicate();
        $this->otherPlace->slug = 'not-selected';
        $this->otherPlace->save();
        $this->operator = User::factory()->create();
        $role = OrganizationRole::factory()->create(['organization_id' => $this->organization->id, 'permissions' => ['places.view', 'places.manage', 'resources.view', 'resources.manage', 'packages.view', 'packages.manage', 'reviews.view', 'reviews.manage', 'bookings.view']]);
        $member = OrganizationUser::create(['organization_id' => $this->organization->id, 'user_id' => $this->operator->id, 'role' => 'staff', 'access_scope' => 'specific', 'is_active' => true]);
        $member->roles()->attach($role->id, ['organization_id' => $this->organization->id]);
        $member->places()->attach($this->place->id, ['organization_id' => $this->organization->id]);
        $this->actingAs($this->operator, 'sanctum');
    }

    public function test_resource_writes_require_permission_and_reject_foreign_resource_ids(): void
    {
        $created = $this->postJson($this->url('/resources'), ['name' => 'Court 2', 'slot_interval_minutes' => 30, 'is_active' => true])->assertCreated();
        $resource = $created->json('id');
        $this->getJson($this->url('/resources/'.$resource))->assertOk();
        $this->patchJson($this->url('/resources/'.$resource), ['name' => 'Court 2', 'slot_interval_minutes' => 15, 'is_active' => false])->assertOk()->assertJsonPath('is_active', false);
        $this->postJson($this->url('/resources'), ['name' => 'Wrong interval', 'slot_interval_minutes' => 17, 'is_active' => true])->assertUnprocessable();
        $foreign = Resource::create(['name' => 'Foreign', 'place_id' => $this->otherPlace->id]);
        $this->patchJson($this->url('/resources/'.$foreign->id), ['name' => 'Stolen', 'slot_interval_minutes' => 30, 'is_active' => true])->assertNotFound();
        $this->getJson($this->url('/resources?per_page=101'))->assertUnprocessable();
        $this->getJson($this->url('/resources?search=Court&per_page=1'))->assertOk()->assertJsonPath('total', 1);
        OrganizationRole::where('organization_id', $this->organization->id)->update(['permissions' => ['places.view', 'resources.view']]);
        $this->postJson($this->url('/resources'), ['name' => 'Denied', 'slot_interval_minutes' => 30, 'is_active' => true])->assertForbidden();
    }

    public function test_schedule_supports_non_admin_permissions_and_invalid_edits_are_atomic(): void
    {
        $resource = Resource::create(['name' => 'Scheduled', 'place_id' => $this->place->id]);
        $data = ['weekdays' => [0, 1], 'opens_at' => '16:00', 'closes_at' => '23:00', 'durations' => [60, 90], 'evening_prices' => true, 'evening_start' => '18:00', 'price_60' => 120, 'price_90' => 180, 'evening_price_60' => 150, 'evening_price_90' => 210];
        $url = $this->url('/resources/'.$resource->id.'/schedule');
        $this->putJson($url, $data)->assertNoContent();
        $this->getJson($url)->assertOk()->assertJsonPath('durations', [60, 90]);
        $this->assertSame(8, $resource->priceRules()->count());
        $this->putJson($url, array_replace($data, ['evening_start' => '23:30']))->assertUnprocessable();
        $this->putJson($url, array_replace($data, ['price_60' => 120.5]))->assertUnprocessable();
        $this->putJson($url, array_replace($data, ['durations' => [45]]))->assertUnprocessable();
        $this->putJson($url, array_replace($data, ['durations' => 'not-an-array']))->assertUnprocessable();
        $this->putJson($url, array_replace($data, ['evening_prices' => 'invalid']))->assertUnprocessable();
        $this->assertSame(8, $resource->priceRules()->count());
        $this->assertSame(120, $resource->priceRules()->orderBy('id')->first()->price_riyal);
    }

    public function test_period_and_session_package_rules_and_resource_scope_are_enforced(): void
    {
        $resource = Resource::create(['name' => 'Eligible', 'place_id' => $this->place->id]);
        $foreign = Resource::create(['name' => 'Foreign', 'place_id' => $this->otherPlace->id]);
        $payload = ['name' => 'Eight sessions', 'benefit_type' => 'session_credits', 'price_riyal' => 780, 'validity_days' => 30, 'session_count' => 8, 'session_duration_minutes' => 60, 'is_active' => true, 'resource_ids' => [$resource->id]];
        $id = $this->postJson($this->url('/packages'), $payload)->assertCreated()->json('id');
        $this->getJson($this->url('/packages/'.$id.'/resources'))->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.id', $resource->id);
        $this->postJson($this->url('/packages'), array_replace($payload, ['resource_ids' => [$foreign->id]]))->assertUnprocessable();
        $this->postJson($this->url('/packages'), array_replace($payload, ['price_riyal' => 1.25]))->assertUnprocessable();
        $this->patchJson($this->url('/packages/'.$id), array_replace($payload, ['benefit_type' => 'period_access', 'is_active' => false]))->assertOk()->assertJsonPath('session_count', null)->assertJsonPath('session_duration_minutes', null);
        $this->getJson($this->url('/packages/'.$id.'/resources'))->assertOk()->assertJsonPath('total', 0);
        $this->getJson($this->url('/packages?is_active=0&per_page=1'))->assertOk()->assertJsonPath('total', 1);
    }

    public function test_working_hours_and_date_exceptions_preserve_the_backend_semantics(): void
    {
        $hour = $this->postJson($this->url('/hours'), ['weekday' => 0, 'opens_at' => '16:00', 'closes_at' => '23:00'])->assertCreated()->json('id');
        $this->patchJson($this->url('/hours/'.$hour), ['weekday' => 0, 'opens_at' => '23:00', 'closes_at' => '16:00'])->assertUnprocessable();
        $this->getJson($this->url('/hours?per_page=1'))->assertOk()->assertJsonPath('total', 1);
        $resource = Resource::create(['name' => 'Court', 'place_id' => $this->place->id]);
        $url = $this->url('/resources/'.$resource->id.'/exceptions');
        $id = $this->putJson($url, ['date' => '2027-01-10', 'is_closed' => true, 'reason' => 'Maintenance'])->assertOk()->assertJsonPath('starts_at', null)->json('id');
        $this->putJson($url, ['date' => '2027-01-10', 'is_closed' => false])->assertUnprocessable();
        $this->putJson($url, ['date' => '2027-01-10', 'is_closed' => false, 'starts_at' => '17:00', 'ends_at' => '22:00'])->assertOk()->assertJsonPath('id', $id);
        $this->getJson($url.'?per_page=1')->assertOk()->assertJsonPath('total', 1);
        $this->deleteJson($url.'/'.$id)->assertNoContent();
        $this->deleteJson($this->url('/hours/'.$hour))->assertNoContent();
    }

    public function test_google_location_and_publishing_fields_cannot_reassign_the_place_or_forge_ratings(): void
    {
        $this->patchJson($this->url(), ['latitude' => 24.8130000, 'longitude' => 46.6310000, 'city' => 'Riyadh', 'district' => 'Yasmin', 'address' => 'Selected address', 'status' => 'draft'])->assertOk()->assertJsonPath('status', 'draft');
        $this->assertEquals(24.813, $this->place->fresh()->latitude);
        $this->patchJson($this->url(), ['latitude' => 91])->assertUnprocessable();
        $this->patchJson($this->url(), ['organization_id' => $this->organization->id])->assertUnprocessable();
        $this->patchJson($this->url(), ['rating_sum' => 999, 'total_reviews' => 999])->assertUnprocessable();
        $this->patchJson($this->url(), ['booking_type' => 'date_only'])->assertUnprocessable();
    }

    public function test_photo_upload_cover_reorder_and_delete_are_place_scoped(): void
    {
        Storage::fake('public');
        $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j9RkAAAAASUVORK5CYII=');
        $first = $this->post($this->url('/images'), ['file' => UploadedFile::fake()->createWithContent('court.png', $png), 'is_cover' => true, 'alt_text' => 'Court'], ['Accept' => 'application/json'])->assertCreated();
        Storage::disk('public')->assertExists($first->json('path'));
        $second = $this->post($this->url('/images'), ['file' => UploadedFile::fake()->createWithContent('facilities.png', $png), 'is_cover' => true], ['Accept' => 'application/json'])->assertCreated();
        $this->assertDatabaseHas('place_images', ['id' => $first->json('id'), 'is_cover' => false]);
        $this->putJson($this->url('/images/order'), ['images' => [['id' => $second->json('id'), 'sort_order' => 0], ['id' => $first->json('id'), 'sort_order' => 1]]])->assertNoContent();
        $this->getJson($this->url('/images?per_page=1'))->assertOk()->assertJsonPath('data.0.id', $second->json('id'))->assertJsonPath('total', 2);
        $this->patchJson($this->url('/images/'.$first->json('id')), ['alt_text' => 'Updated description'])->assertOk();
        $this->postJson($this->url('/images'), ['path' => '../private'])->assertUnprocessable();
        $this->deleteJson($this->url('/images/'.$first->json('id')))->assertNoContent();
        $this->assertDatabaseMissing('place_images', ['id' => $first->json('id')]);
    }

    public function test_review_moderation_updates_stored_rating_totals(): void
    {
        $customer = User::factory()->create();
        $package = Package::create(['place_id' => $this->place->id, 'name' => 'Membership', 'price_riyal' => 299, 'benefit_type' => 'period_access', 'validity_days' => 30]);
        $booking = app(BookingService::class)->purchasePackage($customer, $package->id, (string) Str::uuid());
        $review = Review::create(['user_id' => $customer->id, 'place_id' => $this->place->id, 'booking_id' => $booking->id, 'rating' => 5, 'comment' => 'Good', 'status' => 'pending']);
        $this->patchJson($this->url('/reviews/'.$review->id), ['status' => 'published'])->assertOk();
        $this->assertSame(1, $this->place->fresh()->total_reviews);
        $this->patchJson($this->url('/reviews/'.$review->id), ['status' => 'hidden'])->assertOk();
        $this->assertSame(0, $this->place->fresh()->total_reviews);
    }

    public function test_all_place_collections_deny_unassigned_places(): void
    {
        foreach (['resources', 'packages', 'images', 'hours', 'reviews', 'bookings'] as $collection) {
            $this->getJson('/api/v1/owner/organizations/'.$this->organization->id.'/places/'.$this->otherPlace->id.'/'.$collection)->assertNotFound();
            $this->getJson($this->url('/'.$collection.'?per_page=0'))->assertUnprocessable();
        }
    }

    private function url(string $path = ''): string
    {
        return '/api/v1/owner/organizations/'.$this->organization->id.'/places/'.$this->place->id.$path;
    }
}
