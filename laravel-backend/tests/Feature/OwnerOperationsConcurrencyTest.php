<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\OrganizationUser;
use App\Models\OwnerBookingRequest;
use App\Models\Place;
use App\Models\User;
use App\Services\BookingPayments;
use App\Services\BookingService;
use App\Services\OwnerAdmissionService;
use App\Services\OwnerOperationsService;
use Illuminate\Foundation\Testing\DatabaseMigrations;
use Illuminate\Support\Facades\Concurrency;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Tests\TestCase;

class OwnerOperationsConcurrencyTest extends TestCase
{
    use DatabaseMigrations;

    public function test_concurrent_commands_and_request_decisions_create_one_booking_and_last_session_is_not_overdrawn(): void
    {
        $this->assertSame('mudmar_test', config('database.connections.pgsql.database'));
        $entry = OwnerBookingRequest::factory()->create();
        $entry->package->update(['benefit_type' => 'session_credits', 'session_count' => 1, 'session_duration_minutes' => 60]);
        $place = $entry->place;
        $actor = User::factory()->create();
        OrganizationUser::create(['organization_id' => $place->organization_id, 'user_id' => $actor->id, 'role' => 'owner', 'access_scope' => 'all']);
        $actorId = $actor->id;
        $placeId = $place->id;
        $entryId = $entry->id;
        $connection = config('database.connections.pgsql');
        $data = ['type' => 'package', 'package_id' => $entry->package_id, 'customer_email' => 'concurrent@example.test', 'customer_name' => 'Concurrent customer', 'expected_price_riyal' => 200, 'idempotency_key' => (string) Str::uuid()];
        $manual = static function () use ($actorId, $placeId, $connection, $data): int {
            abort_unless($connection['database'] === 'mudmar_test', 500);
            config(['database.connections.pgsql' => $connection]);
            DB::purge('pgsql');

            return app(OwnerOperationsService::class)->manual(User::findOrFail($actorId), Place::findOrFail($placeId), $data)->id;
        };

        $manualIds = Concurrency::driver('process')->run([$manual, $manual]);

        $this->assertSame($manualIds[0], $manualIds[1]);
        $this->assertDatabaseCount('owner_booking_commands', 1);
        $this->assertDatabaseCount('bookings', 1);
        $accept = static function () use ($actorId, $entryId, $connection): int {
            abort_unless($connection['database'] === 'mudmar_test', 500);
            config(['database.connections.pgsql' => $connection]);
            DB::purge('pgsql');

            return app(OwnerOperationsService::class)->decide(User::findOrFail($actorId), OwnerBookingRequest::findOrFail($entryId), true, null)->booking_id;
        };

        $acceptedIds = Concurrency::driver('process')->run([$accept, $accept]);

        $this->assertSame($acceptedIds[0], $acceptedIds[1]);
        $this->assertDatabaseCount('bookings', 2);
        $booking = Booking::findOrFail($acceptedIds[0]);
        $booking->payments()->update(['status' => 'paid', 'paid_at' => now()]);
        $reference = $booking->reference;
        $admit = static function () use ($actorId, $placeId, $reference, $connection): int {
            abort_unless($connection['database'] === 'mudmar_test', 500);
            config(['database.connections.pgsql' => $connection]);
            DB::purge('pgsql');
            try {
                app(OwnerAdmissionService::class)->confirm(User::findOrFail($actorId), $reference, $placeId, (string) Str::uuid());

                return 201;
            } catch (HttpException $error) {
                return $error->getStatusCode();
            }
        };

        $admissions = Concurrency::driver('process')->run([$admit, $admit]);
        sort($admissions);

        $this->assertSame([201, 409], $admissions);
        $this->assertDatabaseCount('check_ins', 1);
        $this->assertDatabaseCount('package_usage', 1);
        $this->assertDatabaseHas('customer_packages', ['id' => $booking->packageBooking->customerPackage->id, 'remaining_sessions' => 0]);
    }

    public function test_concurrent_collection_records_one_payment_and_keeps_retries_idempotent(): void
    {
        $entry = OwnerBookingRequest::factory()->create();
        $actor = User::factory()->create();
        OrganizationUser::create(['organization_id' => $entry->place->organization_id, 'user_id' => $actor->id, 'role' => 'owner', 'access_scope' => 'all']);
        $booking = app(BookingService::class)->purchasePackage($entry->user, $entry->package_id, (string) Str::uuid());
        app(BookingService::class)->confirmForOwner($booking, $actor);
        $connection = config('database.connections.pgsql');
        $bookingId = $booking->id;
        $actorId = $actor->id;
        $key = (string) Str::uuid();
        $collect = static function () use ($connection, $bookingId, $actorId, $key): int {
            abort_unless($connection['database'] === 'mudmar_test', 500);
            config(['database.connections.pgsql' => $connection]);
            DB::purge('pgsql');

            return app(BookingPayments::class)->collect(Booking::findOrFail($bookingId), User::findOrFail($actorId), $key, 200)->id;
        };
        $ids = Concurrency::driver('process')->run([$collect, $collect]);
        $this->assertSame($ids[0], $ids[1]);
        $this->assertSame(1, $booking->payments()->where('status', 'paid')->count());
        $this->assertSame(200, app(OwnerOperationsService::class)->paid($bookingId));
    }
}
