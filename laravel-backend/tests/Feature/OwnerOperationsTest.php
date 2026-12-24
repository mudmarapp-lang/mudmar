<?php

namespace Tests\Feature;

use App\Mail\AppNotice;
use App\Models\Booking;
use App\Models\Category;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Models\OrganizationUser;
use App\Models\Package;
use App\Models\Place;
use App\Models\Resource;
use App\Models\User;
use App\Services\BookingAccessService;
use App\Services\BookingService;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Tests\TestCase;

class OwnerOperationsTest extends TestCase
{
    use RefreshDatabase;

    private function workspace(): array
    {
        $this->travelTo(CarbonImmutable::parse('2026-12-16T09:00:00+03:00'));
        $organization = Organization::create(['name' => 'Sports', 'slug' => (string) Str::uuid()]);
        $owner = User::factory()->create();
        OrganizationUser::create(['organization_id' => $organization->id, 'user_id' => $owner->id, 'role' => 'owner', 'access_scope' => 'all']);
        $category = Category::create(['name' => 'Padel', 'slug' => (string) Str::uuid()]);
        $place = Place::create(['organization_id' => $organization->id, 'category_id' => $category->id, 'name' => 'Venue', 'slug' => (string) Str::uuid(), 'address' => 'Riyadh', 'city' => 'Riyadh', 'status' => 'published', 'booking_type' => 'both']);
        $resource = Resource::create(['place_id' => $place->id, 'name' => 'Court', 'is_active' => true, 'slot_interval_minutes' => 30]);
        foreach (range(0, 6) as $day) {
            $place->openingHours()->create(['weekday' => $day, 'opens_at' => '00:00', 'closes_at' => '23:59']);
            $resource->availabilityRules()->create(['weekday' => $day, 'starts_at' => '00:00', 'ends_at' => '23:59']);
            $resource->priceRules()->create(['weekday' => $day, 'starts_at' => '00:00', 'ends_at' => '23:59', 'duration_minutes' => 60, 'price_riyal' => 120]);
        }
        $resource->bookingOptions()->create(['duration_minutes' => 60]);
        $package = Package::create(['place_id' => $place->id, 'name' => 'Two visits', 'price_riyal' => 200, 'benefit_type' => 'session_credits', 'validity_days' => 30, 'session_count' => 2, 'session_duration_minutes' => 60]);

        return [$owner, $place, $resource, $package];
    }

    private function slot(User $owner, Resource $resource, string $start, string $key): Booking
    {
        $booking = app(BookingService::class)->reserveSlot(User::factory()->create(), $resource->id, $start, 60, $key);

        return app(BookingService::class)->confirmForOwner($booking, $owner);
    }

    public function test_operational_place_selector_returns_stored_rating_fields_and_pagination(): void
    {
        [$owner, $place] = $this->workspace();
        $this->actingAs($owner, 'sanctum')->getJson('/api/v1/owner/places?permission=bookings.manage&per_page=1')
            ->assertOk()->assertJsonPath('data.0.id', $place->id)->assertJsonPath('data.0.total_reviews', 0)
            ->assertJsonPath('per_page', 1)->assertJsonPath('total', 1);
    }

    public function test_dashboard_calculates_riyadh_day_net_refunds_and_per_booking_outstanding(): void
    {
        [$owner, $place, $resource, $package] = $this->workspace();
        $first = $this->slot($owner, $resource, '2026-12-16T10:00:00+03:00', 'morning');
        $first->payments()->update(['status' => 'paid', 'paid_at' => now()]);
        $first->payments()->first()->refunds()->create(['amount_riyal' => 20, 'status' => 'succeeded']);
        $second = $this->slot($owner, $resource, '2026-12-16T11:00:00+03:00', 'unpaid');
        $booking = app(BookingService::class)->purchasePackage(User::factory()->create(), $package->id, 'package');
        app(BookingService::class)->confirmForOwner($booking, $owner);
        $this->slot($owner, $resource, '2026-12-17T00:30:00+03:00', 'tomorrow');
        $customer = User::factory()->create();
        $this->actingAs($customer, 'sanctum')->postJson('/api/v1/booking-requests', ['place_id' => $place->id, 'type' => 'package', 'package_id' => $package->id, 'idempotency_key' => (string) Str::uuid()])->assertCreated();

        $this->actingAs($owner, 'sanctum')->getJson('/api/v1/owner/dashboard?date=2026-12-16')->assertOk()
            ->assertJsonPath('bookings.total', 3)->assertJsonPath('bookings.slots', 2)->assertJsonPath('bookings.packages', 1)
            ->assertJsonPath('financial.confirmed_value_riyal', 440)->assertJsonPath('financial.collected_riyal', 100)->assertJsonPath('financial.outstanding_riyal', 340)
            ->assertJsonPath('pending_requests', 1)->assertJsonPath('next_booking.id', $first->id)->assertJsonPath('next_booking.payment_state', 'partially_refunded');
        $this->getJson('/api/v1/owner/dashboard?date=2026-12-17')->assertOk()->assertJsonPath('bookings.total', 1);
        $this->getJson('/api/v1/owner/dashboard?date=bad')->assertUnprocessable();
        $this->getJson('/api/v1/owner/bookings?per_page=1&type=slot&date=2026-12-16')->assertOk()->assertJsonPath('total', 2)->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/owner/bookings?per_page=101')->assertUnprocessable();
        $this->getJson('/api/v1/owner/bookings/'.$second->id.'/payments?per_page=1')->assertOk()->assertJsonPath('total', 1)->assertJsonMissingPath('data.0.provider_reference');
    }

    public function test_staff_scope_hides_financials_and_other_places_and_customers_cannot_read_owner_data(): void
    {
        [$owner, $place, $resource] = $this->workspace();
        $booking = $this->slot($owner, $resource, '2026-12-16T10:00:00+03:00', 'visible');
        [$otherOwner, $otherPlace, $otherResource] = $this->workspace();
        $foreign = $this->slot($otherOwner, $otherResource, '2026-12-16T10:00:00+03:00', 'foreign');
        $staff = User::factory()->create();
        $member = OrganizationUser::create(['organization_id' => $place->organization_id, 'user_id' => $staff->id, 'role' => 'staff', 'access_scope' => 'specific']);
        $member->places()->attach($place->id, ['organization_id' => $place->organization_id]);
        $role = OrganizationRole::create(['organization_id' => $place->organization_id, 'name' => 'Viewer', 'permissions' => ['bookings.view']]);
        $member->roles()->attach($role->id, ['organization_id' => $place->organization_id]);
        $this->actingAs($staff, 'sanctum')->getJson('/api/v1/owner/dashboard?organization_id='.$place->organization_id)->assertOk()->assertJsonPath('bookings.total', 1)->assertJsonPath('financial', null)->assertJsonPath('next_booking.total_riyal', null)->assertJsonPath('abilities.requests', false);
        $this->getJson('/api/v1/owner/bookings/'.$foreign->id)->assertNotFound();
        $this->getJson('/api/v1/owner/dashboard?place_id='.$otherPlace->id)->assertNotFound();
        $this->getJson('/api/v1/owner/bookings/'.$booking->id.'/payments')->assertNotFound();
        $this->postJson('/api/v1/owner/places/'.$place->id.'/quote', ['type' => 'slot'])->assertNotFound();
        $this->actingAs(User::factory()->create(), 'sanctum')->getJson('/api/v1/owner/dashboard')->assertForbidden();
    }

    public function test_manual_booking_requotes_confirms_without_payment_and_retries_are_idempotent(): void
    {
        [$owner, $place, $resource] = $this->workspace();
        $data = ['type' => 'slot', 'resource_id' => $resource->id, 'starts_at' => '2026-12-16T10:00:00+03:00', 'duration_minutes' => 60];
        $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/places/'.$place->id.'/quote', $data)->assertOk()->assertJsonPath('price_riyal', 120);
        $this->getJson('/api/v1/owner/places/'.$place->id.'/resources/'.$resource->id.'/availability?date=2026-12-16&duration_minutes=60&per_page=1')->assertOk()->assertJsonCount(1, 'data');
        $payload = $data + ['customer_email' => 'guest@example.test', 'customer_name' => 'Guest', 'idempotency_key' => (string) Str::uuid(), 'expected_price_riyal' => 120];
        $id = $this->postJson('/api/v1/owner/places/'.$place->id.'/bookings', $payload)->assertCreated()->assertJsonPath('status', 'confirmed')->assertJsonPath('payment_state', 'unpaid')->json('id');
        $this->postJson('/api/v1/owner/places/'.$place->id.'/bookings', $payload)->assertCreated()->assertJsonPath('id', $id);
        $this->postJson('/api/v1/owner/places/'.$place->id.'/bookings', [...$payload, 'customer_name' => 'Changed'])->assertConflict();
        $this->postJson('/api/v1/owner/places/'.$place->id.'/bookings', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
        $this->postJson('/api/v1/owner/places/'.$place->id.'/bookings', [...$payload, 'starts_at' => '2026-12-16T12:00:00+03:00', 'expected_price_riyal' => 1, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
        $this->assertDatabaseCount('bookings', 1);
        $this->assertDatabaseCount('payments', 1);
        $this->assertDatabaseHas('bookings', ['id' => $id, 'created_by_id' => $owner->id]);
        $this->postJson('/api/v1/owner/places/'.$place->id.'/quote', [...$data, 'status' => 'confirmed'])->assertUnprocessable();
    }

    public function test_request_acceptance_is_distinct_from_holds_and_rechecks_price_and_availability(): void
    {
        [$owner, $place, $resource, $package] = $this->workspace();
        $customer = User::factory()->create();
        $payload = ['place_id' => $place->id, 'type' => 'slot', 'resource_id' => $resource->id, 'starts_at' => '2026-12-16T10:00:00+03:00', 'duration_minutes' => 60, 'idempotency_key' => (string) Str::uuid()];
        Mail::fake();
        $id = $this->actingAs($customer, 'sanctum')->postJson('/api/v1/booking-requests', $payload)->assertCreated()->json('id');
        $this->postJson('/api/v1/booking-requests', $payload)->assertCreated()->assertJsonPath('id', $id);
        Mail::assertSent(AppNotice::class, 2);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->hasTo($owner->email) && $mail->heading === 'طلب حجز جديد');
        $this->assertDatabaseCount('bookings', 0);
        $this->slot($owner, $resource, '2026-12-16T10:00:00+03:00', 'conflicting');
        $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/booking-requests/'.$id.'/accept')->assertConflict();
        $this->assertDatabaseHas('owner_booking_requests', ['id' => $id, 'status' => 'pending', 'booking_id' => null]);
        $this->postJson('/api/v1/owner/booking-requests/'.$id.'/reject', ['reason' => 'Time unavailable'])->assertOk()->assertJsonPath('status', 'rejected');
        $this->postJson('/api/v1/owner/booking-requests/'.$id.'/reject', ['reason' => 'Time unavailable'])->assertOk();
        $this->postJson('/api/v1/owner/booking-requests/'.$id.'/accept')->assertConflict();
        $packagePayload = ['place_id' => $place->id, 'type' => 'package', 'package_id' => $package->id, 'idempotency_key' => (string) Str::uuid()];
        $next = $this->actingAs($customer, 'sanctum')->postJson('/api/v1/booking-requests', $packagePayload)->assertCreated()->json('id');
        $package->update(['price_riyal' => 300]);
        $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/booking-requests/'.$next.'/accept')->assertConflict();
        $package->update(['price_riyal' => 200]);
        $accepted = $this->postJson('/api/v1/owner/booking-requests/'.$next.'/accept')->assertOk()->assertJsonPath('status', 'accepted')->json('booking_id');
        $this->postJson('/api/v1/owner/booking-requests/'.$next.'/accept')->assertOk()->assertJsonPath('booking_id', $accepted);
        $this->assertDatabaseCount('customer_packages', 1);
        $this->getJson('/api/v1/owner/booking-requests?status=rejected&per_page=1')->assertOk()->assertJsonPath('total', 1);
        $this->getJson('/api/v1/owner/booking-requests?per_page=101')->assertUnprocessable();
        $this->assertDatabaseHas('owner_booking_requests', ['id' => $next, 'decided_by' => $owner->id]);
    }

    public function test_expired_requests_and_foreign_requests_cannot_be_accepted(): void
    {
        [$owner, $place, , $package] = $this->workspace();
        $id = $this->actingAs(User::factory()->create(), 'sanctum')->postJson('/api/v1/booking-requests', ['place_id' => $place->id, 'type' => 'package', 'package_id' => $package->id, 'idempotency_key' => (string) Str::uuid()])->assertCreated()->json('id');
        $this->actingAs(User::factory()->create(['is_admin' => false]), 'sanctum')->postJson('/api/v1/owner/booking-requests/'.$id.'/accept')->assertNotFound();
        $this->travel(2)->days();
        $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/booking-requests/'.$id.'/accept')->assertStatus(410);
        $this->getJson('/api/v1/owner/booking-requests?status=expired')->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.status', 'expired');
        $this->assertDatabaseCount('bookings', 0);
    }

    public function test_slot_checkin_requires_payment_and_time_and_replays_never_duplicate_admission(): void
    {
        [$owner, $place, $resource] = $this->workspace();
        $booking = $this->slot($owner, $resource, '2026-12-16T10:00:00+03:00', 'admit');
        $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/checkins/resolve', ['place_id' => $place->id, 'code' => $booking->reference])->assertOk()->assertJsonPath('eligible', false)->assertJsonPath('reason', 'unpaid');
        $payload = ['place_id' => $place->id, 'code' => $booking->reference, 'idempotency_key' => (string) Str::uuid()];
        $this->postJson('/api/v1/owner/checkins', $payload)->assertConflict();
        $booking->payments()->update(['status' => 'paid', 'paid_at' => now()]);
        $this->postJson('/api/v1/owner/checkins/resolve', ['place_id' => $place->id, 'code' => $booking->reference])->assertJsonPath('reason', 'not_started');
        $code = app(BookingAccessService::class)->issue($booking)['code'];
        $this->travelTo(CarbonImmutable::parse('2026-12-16T10:01:00+03:00'));
        $this->postJson('/api/v1/owner/checkins/resolve', ['place_id' => $place->id, 'code' => $code])->assertOk()->assertJsonPath('eligible', true);
        $id = $this->postJson('/api/v1/owner/checkins', $payload)->assertCreated()->json('id');
        $this->postJson('/api/v1/owner/checkins', $payload)->assertCreated()->assertJsonPath('id', $id);
        $this->postJson('/api/v1/owner/checkins', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
        $this->assertDatabaseCount('check_ins', 1);
        $this->travel(2)->hours();
        $this->postJson('/api/v1/owner/checkins/resolve', ['place_id' => $place->id, 'code' => $code])->assertJsonPath('eligible', false);
    }

    public function test_each_explicit_session_confirmation_consumes_once_and_retries_cannot_overdraw(): void
    {
        [$owner, $place, , $package] = $this->workspace();
        $booking = app(BookingService::class)->purchasePackage(User::factory()->create(), $package->id, 'session');
        app(BookingService::class)->confirmForOwner($booking, $owner);
        $booking->payments()->update(['status' => 'paid', 'paid_at' => now()]);
        $payload = ['place_id' => $place->id, 'code' => $booking->reference, 'idempotency_key' => (string) Str::uuid()];
        $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/checkins', $payload)->assertCreated();
        $this->postJson('/api/v1/owner/checkins', $payload)->assertCreated();
        $this->assertDatabaseHas('customer_packages', ['remaining_sessions' => 1]);
        $this->postJson('/api/v1/owner/checkins', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertCreated()->assertJsonPath('remaining_sessions', 0);
        $this->travel(1)->days();
        $this->postJson('/api/v1/owner/checkins', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
        $this->assertDatabaseCount('check_ins', 2);
        $this->assertDatabaseCount('package_usage', 2);
        $this->assertDatabaseHas('customer_packages', ['remaining_sessions' => 0]);
        DB::statement('SET CONSTRAINTS ALL IMMEDIATE');
    }

    public function test_manual_phone_identity_reuses_existing_account_without_changing_its_name_or_verification(): void
    {
        [$owner, $place, , $package] = $this->workspace();
        $customer = User::factory()->create(['name' => 'Existing identity', 'phone' => '+966551234567', 'phone_verified_at' => null]);
        $payload = ['type' => 'package', 'package_id' => $package->id, 'customer_phone' => '0551234567', 'customer_name' => 'Different label', 'expected_price_riyal' => 200, 'idempotency_key' => (string) Str::uuid()];

        $id = $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/places/'.$place->id.'/bookings', $payload)->assertCreated()->assertJsonPath('customer_name', 'Existing identity')->json('id');

        $this->assertDatabaseHas('bookings', ['id' => $id, 'user_id' => $customer->id]);
        $this->assertDatabaseHas('users', ['id' => $customer->id, 'name' => 'Existing identity', 'phone' => '+966551234567', 'phone_verified_at' => null]);
        $customer->forceFill(['is_active' => false])->save();
        $this->postJson('/api/v1/owner/places/'.$place->id.'/bookings', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertUnprocessable();
        $this->assertDatabaseCount('bookings', 1);
        $this->postJson('/api/v1/owner/places/'.$place->id.'/bookings', $payload + ['customer_email' => 'different@example.test'])->assertUnprocessable();
    }

    public function test_overpayment_on_one_booking_does_not_reduce_another_bookings_outstanding_balance(): void
    {
        [$owner, , $resource] = $this->workspace();
        $first = $this->slot($owner, $resource, '2026-12-16T10:00:00+03:00', 'overpaid');
        $first->payments()->update(['status' => 'paid', 'amount_riyal' => 200, 'paid_at' => now()]);
        $this->slot($owner, $resource, '2026-12-16T11:00:00+03:00', 'outstanding');

        $this->actingAs($owner, 'sanctum')->getJson('/api/v1/owner/dashboard')->assertOk()->assertJsonPath('financial.confirmed_value_riyal', 240)->assertJsonPath('financial.collected_riyal', 200)->assertJsonPath('financial.outstanding_riyal', 120);
    }

    public function test_checkin_rejects_wrong_place_revoked_pass_and_unknown_non_uuid_code_without_a_server_error(): void
    {
        [$owner, $place, $resource] = $this->workspace();
        $booking = $this->slot($owner, $resource, '2026-12-16T10:00:00+03:00', 'wrong-place');
        $booking->payments()->update(['status' => 'paid', 'paid_at' => now()]);
        [, $otherPlace] = $this->workspace();
        OrganizationUser::create(['organization_id' => $otherPlace->organization_id, 'user_id' => $owner->id, 'role' => 'owner', 'access_scope' => 'all']);
        $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/checkins/resolve', ['place_id' => $otherPlace->id, 'code' => $booking->reference])->assertUnprocessable();
        $this->postJson('/api/v1/owner/checkins/resolve', ['place_id' => $place->id, 'code' => 'not-a-valid-code'])->assertNotFound();
        $code = app(BookingAccessService::class)->issue($booking)['code'];
        $booking->accessPasses()->update(['revoked_at' => now()]);
        $this->travelTo(CarbonImmutable::parse('2026-12-16T10:01:00+03:00'));
        $this->postJson('/api/v1/owner/checkins/resolve', ['place_id' => $place->id, 'code' => $code])->assertOk()->assertJsonPath('eligible', false)->assertJsonPath('reason', 'expired_or_revoked');
        $this->postJson('/api/v1/owner/checkins', ['place_id' => $place->id, 'code' => $code, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
        $this->assertDatabaseCount('check_ins', 0);
    }

    public function test_guests_cannot_access_any_operation_and_pagination_is_validated(): void
    {
        [$owner, $place, $resource] = $this->workspace();
        foreach (['owner/dashboard', 'owner/bookings', 'owner/booking-requests', 'owner/places?permission=bookings.manage'] as $path) {
            $this->getJson('/api/v1/'.$path)->assertUnauthorized();
        }
        foreach (['booking-requests', 'owner/checkins/resolve', 'owner/checkins', 'owner/places/'.$place->id.'/bookings', 'owner/places/'.$place->id.'/quote'] as $path) {
            $this->postJson('/api/v1/'.$path, [])->assertUnauthorized();
        }
        $this->actingAs($owner, 'sanctum')->getJson('/api/v1/owner/places/'.$place->id.'/resources/'.$resource->id.'/availability?date=2026-12-16&duration_minutes=60&per_page=101')->assertUnprocessable()->assertJsonValidationErrors('per_page');
        $this->getJson('/api/v1/owner/bookings?page=0')->assertUnprocessable()->assertJsonValidationErrors('page');
        $this->getJson('/api/v1/owner/booking-requests?status=anything')->assertUnprocessable()->assertJsonValidationErrors('status');
    }

    public function test_period_pass_allows_one_entry_per_riyadh_day_and_does_not_consume_sessions(): void
    {
        [$owner, $place, , $package] = $this->workspace();
        $package->update(['benefit_type' => 'period_access', 'session_count' => null, 'session_duration_minutes' => null]);
        $booking = app(BookingService::class)->purchasePackage(User::factory()->create(), $package->id, 'period');
        app(BookingService::class)->confirmForOwner($booking, $owner);
        $booking->payments()->update(['status' => 'paid', 'paid_at' => now()]);
        $payload = ['place_id' => $place->id, 'code' => $booking->reference, 'idempotency_key' => (string) Str::uuid()];
        $first = $this->actingAs($owner, 'sanctum')->postJson('/api/v1/owner/checkins', $payload)->assertCreated()->json('id');
        $this->postJson('/api/v1/owner/checkins', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
        $this->travel(1)->days();
        $this->postJson('/api/v1/owner/checkins', $payload)->assertCreated()->assertJsonPath('id', $first);
        $this->postJson('/api/v1/owner/checkins', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertCreated();
        $this->assertDatabaseCount('check_ins', 2);
        $this->assertDatabaseCount('package_usage', 0);
    }
}
