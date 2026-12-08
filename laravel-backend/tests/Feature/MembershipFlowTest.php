<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MembershipFlowTest extends TestCase
{
    use RefreshDatabase;

    private function package(): Package
    {
        $org = Organization::create(['name' => 'Club', 'slug' => 'club']);
        $category = Category::create(['name' => 'Gym', 'slug' => 'gym']);
        $place = Place::create(['organization_id' => $org->id, 'category_id' => $category->id, 'name' => 'Gym', 'slug' => 'gym', 'address' => 'Riyadh', 'booking_type' => 'packages', 'status' => 'published', 'whatsapp' => '+966511111111']);

        return Package::create(['place_id' => $place->id, 'name' => 'Monthly', 'price_riyal' => 299, 'benefit_type' => 'period_access', 'validity_days' => 30]);
    }

    public function test_submission_stays_pending_and_customer_cannot_activate_it(): void
    {
        $package = $this->package();
        $user = User::factory()->create();
        $payload = ['type' => 'package', 'package_id' => $package->id, 'confirmation_method' => 'whatsapp', 'notes' => 'Evening visit', 'idempotency_key' => 'membership-request'];
        $this->postJson('/api/v1/bookings', $payload)->assertUnauthorized();
        $this->actingAs($user, 'sanctum');
        $id = $this->postJson('/api/v1/bookings', $payload)->assertCreated()->assertJsonPath('status', 'pending')->assertJsonPath('confirmation_method', 'whatsapp')->json('id');
        $this->postJson('/api/v1/bookings', $payload)->assertCreated()->assertJsonPath('id', $id);
        $this->postJson('/api/v1/bookings', [...$payload, 'confirmation_method' => 'pay_on_arrival'])->assertConflict();
        $this->postJson('/api/v1/bookings', [...$payload, 'confirmation_method' => 'card'])->assertUnprocessable()->assertJsonValidationErrors('confirmation_method');
        $this->postJson("/api/v1/bookings/$id/confirm")->assertForbidden();
        $this->getJson("/api/v1/bookings/$id/access")->assertUnprocessable();
        $this->assertDatabaseCount('bookings', 1);
        $this->assertDatabaseCount('customer_packages', 0);
        $this->assertDatabaseCount('access_passes', 0);
        $this->assertDatabaseHas('bookings', ['id' => $id, 'status' => 'pending', 'notes' => 'Evening visit']);
    }

    public function test_entry_code_is_owned_stable_and_unavailable_after_revocation_or_expiry(): void
    {
        $this->travelTo(now()->setDate(2026, 12, 8)->setTime(12, 0));
        $package = $this->package();
        $owner = User::factory()->create();
        $booking = app(BookingService::class)->purchasePackage($owner, $package->id, 'access-request');
        app(BookingService::class)->confirm($booking, User::factory()->create(['is_admin' => true]));
        $this->actingAs(User::factory()->create(), 'sanctum')->getJson("/api/v1/bookings/$booking->id/access")->assertForbidden();
        $this->getJson("/api/v1/bookings/$booking->id")->assertForbidden();
        $this->actingAs($owner, 'sanctum');
        $code = $this->getJson("/api/v1/bookings/$booking->id/access")->assertOk()->json('code');
        $this->assertMatchesRegularExpression('/^MD-[A-F0-9]{12}$/', $code);
        $this->getJson("/api/v1/bookings/$booking->id/access")->assertOk()->assertJsonPath('code', $code);
        $this->assertDatabaseCount('access_passes', 1);
        $this->getJson("/api/v1/bookings/$booking->id")->assertJsonMissingPath('code')->assertJsonPath('package_booking.customer_package.status', 'active');
        $booking->packageBooking->customerPackage->accessPasses()->first()->update(['revoked_at' => now()]);
        $this->getJson("/api/v1/bookings/$booking->id/access")->assertUnprocessable();
        $this->travel(31)->days();
        $this->getJson("/api/v1/bookings/$booking->id/access")->assertUnprocessable();
        $this->getJson('/api/v1/bookings?status=active')->assertJsonPath('total', 0);
        $this->getJson('/api/v1/bookings?status=expired')->assertJsonPath('total', 1);
    }

    public function test_status_filters_precede_pagination_and_exclude_other_customers(): void
    {
        $package = $this->package();
        $user = User::factory()->create();
        $service = app(BookingService::class);
        $first = $service->purchasePackage($user, $package->id, 'pending-first');
        $second = $service->purchasePackage($user, $package->id, 'pending-second');
        $active = $service->purchasePackage($user, $package->id, 'active-third');
        $service->confirm($active, User::factory()->create(['is_admin' => true]));
        $service->purchasePackage(User::factory()->create(), $package->id, 'someone-else');
        $this->actingAs($user, 'sanctum')->getJson('/api/v1/bookings?status=pending&per_page=1')->assertOk()->assertJsonPath('total', 2)->assertJsonPath('data.0.id', $second->id)->assertJsonPath('last_page', 2);
        $this->getJson('/api/v1/bookings?status=pending&per_page=1&page=2')->assertJsonPath('data.0.id', $first->id);
        $this->getJson('/api/v1/bookings?status=active')->assertJsonPath('total', 1)->assertJsonPath('data.0.id', $active->id);
        $this->getJson('/api/v1/bookings?status=unknown')->assertUnprocessable()->assertJsonValidationErrors('status');
    }
}
