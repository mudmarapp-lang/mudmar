<?php

namespace Tests\Feature;

use App\Contracts\PaymentGateway;
use App\Models\Booking;
use App\Models\OrganizationUser;
use App\Models\OwnerBookingRequest;
use App\Models\Payment;
use App\Models\Resource;
use App\Models\User;
use App\Services\BookingAccessService;
use App\Services\BookingLifecycle;
use App\Services\BookingPayments;
use App\Services\BookingService;
use App\Services\OwnerAdmissionService;
use App\Services\PaymentService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class BookingLifecycleTest extends TestCase
{
    use RefreshDatabase;

    public static function kinds(): array
    {
        return [['slot'], ['period_access'], ['session_credits']];
    }

    /** @return array{Booking, User} */
    private function reserve(string $kind, string $method = 'pay_on_arrival', int $price = 200): array
    {
        $this->travelTo(now()->setDate(2026, 12, 21)->setTime(9, 0));
        $entry = OwnerBookingRequest::factory()->create();
        $place = $entry->place;
        $place->update(['booking_type' => 'both']);
        $actor = User::factory()->create();
        OrganizationUser::create(['organization_id' => $place->organization_id, 'user_id' => $actor->id, 'role' => 'owner', 'access_scope' => 'all']);
        if ($kind === 'slot') {
            $resource = Resource::create(['place_id' => $place->id, 'name' => 'Court', 'slot_interval_minutes' => 30]);
            foreach (range(0, 6) as $day) {
                $place->openingHours()->create(['weekday' => $day, 'opens_at' => '00:00', 'closes_at' => '23:59']);
                $resource->availabilityRules()->create(['weekday' => $day, 'starts_at' => '00:00', 'ends_at' => '23:59']);
                $resource->priceRules()->create(['weekday' => $day, 'starts_at' => '00:00', 'ends_at' => '23:59', 'duration_minutes' => 60, 'price_riyal' => $price]);
            }
            $resource->bookingOptions()->create(['duration_minutes' => 60]);
            $booking = app(BookingService::class)->reserveSlot($entry->user, $resource->id, now()->addHour()->toIso8601String(), 60, (string) Str::uuid(), method: $method);
        } else {
            $entry->package->update(['price_riyal' => $price, 'benefit_type' => $kind, 'session_count' => $kind === 'session_credits' ? 1 : null, 'session_duration_minutes' => $kind === 'session_credits' ? 60 : null]);
            $booking = app(BookingService::class)->purchasePackage($entry->user, $entry->package_id, (string) Str::uuid(), confirmationMethod: $method);
        }

        return [$booking, $actor];
    }

    private function gateway(): LifecycleGateway
    {
        config(['payments.default' => 'test', 'payments.url' => 'https://example.test', 'payments.gateways.test' => [
            'driver' => LifecycleGateway::class, 'mode' => 'sandbox', 'sandbox' => ['key' => 'test', 'password' => 'test'],
        ]]);
        $gateway = new LifecycleGateway;
        $this->app->bind(LifecycleGateway::class, fn () => $gateway);

        return $gateway;
    }

    #[DataProvider('kinds')]
    public function test_confirmation_collection_and_admission_share_one_contract(string $kind): void
    {
        [$booking, $actor] = $this->reserve($kind);
        $this->actingAs($booking->user, 'sanctum')->getJson('/api/v1/bookings/'.$booking->id)
            ->assertOk()->assertJsonPath('booking_status', 'pending')->assertJsonPath('payment_status', 'unpaid')
            ->assertJsonPath('access_status', 'awaiting_confirmation')->assertJsonMissingPath('user');
        $this->actingAs($actor, 'sanctum')->postJson('/api/v1/owner/bookings/'.$booking->id.'/confirm')
            ->assertOk()->assertJsonPath('booking_status', 'confirmed')->assertJsonPath('payment_status', 'unpaid')
            ->assertJsonPath('access_status', 'payment_required')->assertJsonPath('can_check_in', false);
        $code = app(BookingAccessService::class)->issue($booking->fresh())['code'];
        $this->assertSame($booking->id, $booking->accessPasses()->sole()->booking_id);
        $this->postJson('/api/v1/owner/checkins', ['place_id' => $booking->place_id, 'code' => $code, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
        $payload = ['amount_riyal' => 200, 'idempotency_key' => (string) Str::uuid()];
        $this->postJson('/api/v1/owner/bookings/'.$booking->id.'/collect-payment', $payload)->assertOk()->assertJsonPath('payment_status', 'paid');
        $this->postJson('/api/v1/owner/bookings/'.$booking->id.'/collect-payment', $payload)->assertOk();
        $this->assertSame(1, $booking->payments()->where('status', 'paid')->count());
        $this->assertSame(0, $booking->payments()->where('provider', 'pay_on_arrival')->where('status', 'pending')->count());
        $this->postJson('/api/v1/owner/bookings/'.$booking->id.'/collect-payment', [...$payload, 'amount_riyal' => 199])->assertConflict();
        if ($kind === 'slot') {
            $this->assertSame('not_started', app(BookingLifecycle::class)->admissionBlocked($booking->fresh()));
            $this->travel(1)->hours();
        }
        $payload = ['place_id' => $booking->place_id, 'code' => $code, 'idempotency_key' => (string) Str::uuid()];
        $id = $this->postJson('/api/v1/owner/checkins', $payload)->assertCreated()->json('id');
        $this->postJson('/api/v1/owner/checkins', $payload)->assertCreated()->assertJsonPath('id', $id);
        if ($kind === 'session_credits') {
            $this->assertSame('completed', $booking->fresh()->status);
            $this->assertSame('exhausted', app(BookingLifecycle::class)->snapshot($booking->fresh())['access_status']);
        } else {
            $this->assertSame('already_checked_in', app(BookingLifecycle::class)->admissionBlocked($booking->fresh()));
        }
        $this->assertDatabaseCount('check_ins', 1);
        $this->postJson('/api/v1/owner/checkins', [...$payload, 'idempotency_key' => (string) Str::uuid()])->assertConflict();
    }

    #[DataProvider('kinds')]
    public function test_online_payment_confirmation_and_duplicate_callbacks_are_consistent(string $kind): void
    {
        $gateway = $this->gateway();
        [$booking] = $this->reserve($kind, 'online');
        $payment = app(PaymentService::class)->start($booking, 'en');
        $this->assertSame($payment->id, app(PaymentService::class)->start($booking, 'en')->id);
        $this->assertSame('processing', app(BookingLifecycle::class)->snapshot($booking->fresh())['payment_status']);
        $gateway->order = ['status' => 'paid', 'order_id' => 'order-1'];
        app(PaymentService::class)->callback($payment, ['event' => 'paid']);
        app(PaymentService::class)->callback($payment->fresh(), ['event' => 'paid']);
        $this->assertSame('confirmed', $booking->fresh()->status);
        $this->assertSame('paid', app(BookingLifecycle::class)->snapshot($booking->fresh())['payment_status']);
        $this->assertSame(1, $booking->statusHistory()->where('to_status', 'confirmed')->count());
        $this->assertDatabaseCount('payments', 1);
    }

    #[DataProvider('kinds')]
    public function test_expiry_filters_and_late_payment_do_not_reactivate_a_booking(string $kind): void
    {
        $gateway = $this->gateway();
        [$booking, $actor] = $this->reserve($kind, 'online');
        $payment = app(PaymentService::class)->start($booking, 'en');
        $this->travel(19)->minutes();
        $this->actingAs($booking->user, 'sanctum')->getJson('/api/v1/bookings?status=pending&per_page=1')->assertOk()->assertJsonPath('total', 0);
        $this->getJson('/api/v1/bookings?status=expired&per_page=1')->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.booking_status', 'expired');
        $this->actingAs($actor, 'sanctum')->postJson('/api/v1/owner/bookings/'.$booking->id.'/confirm')->assertUnprocessable();
        app(BookingService::class)->expireHolds();
        $this->assertSame('expired', $booking->fresh()->status);
        $gateway->order = ['status' => 'paid', 'order_id' => 'late-order'];
        $result = app(PaymentService::class)->check($payment);
        $this->assertTrue($result->needs_review);
        $this->assertSame('paid', $result->status);
        $this->assertSame('expired', $booking->fresh()->status);
        $this->assertSame(0, $booking->accessPasses()->count());
        if ($kind === 'slot') {
            $this->assertFalse($booking->fresh()->slotBooking->blocks_availability);
        }
    }

    #[DataProvider('kinds')]
    public function test_failed_checkout_restores_manual_confirmation_and_contact_channel(string $kind): void
    {
        $gateway = $this->gateway();
        [$booking, $actor] = $this->reserve($kind, 'whatsapp');
        $payment = app(PaymentService::class)->start($booking, 'en');
        $gateway->order = ['status' => 'failed', 'order_id' => 'failed-order'];
        app(PaymentService::class)->check($payment);
        $state = app(BookingLifecycle::class)->snapshot($booking->fresh());
        $this->assertSame('whatsapp', $state['contact_channel']);
        $this->assertSame('pay_on_arrival', $state['payment_method']);
        $this->assertTrue(app(BookingLifecycle::class)->canConfirm($booking->fresh()));
        app(BookingService::class)->confirmForOwner($booking->fresh(), $actor);
        $this->assertSame('confirmed', $booking->fresh()->status);
    }

    #[DataProvider('kinds')]
    public function test_free_bookings_do_not_require_collection_and_cancellation_revokes_access(string $kind): void
    {
        [$booking, $actor] = $this->reserve($kind, price: 0);
        app(BookingService::class)->confirmForOwner($booking, $actor);
        app(BookingAccessService::class)->issue($booking->fresh());
        $this->assertSame('paid', app(BookingLifecycle::class)->snapshot($booking->fresh())['payment_status']);
        $this->assertDatabaseCount('payments', 0);
        $this->actingAs($actor, 'sanctum')->postJson('/api/v1/owner/bookings/'.$booking->id.'/cancel')->assertOk()->assertJsonPath('booking_status', 'cancelled');
        $this->assertNotNull($booking->accessPasses()->sole()->revoked_at);
    }

    #[DataProvider('kinds')]
    public function test_refund_balance_controls_cancellation_consistently(string $kind): void
    {
        [$booking, $actor] = $this->reserve($kind);
        app(BookingService::class)->confirmForOwner($booking, $actor);
        $payment = app(BookingPayments::class)->collect($booking, $actor, (string) Str::uuid(), 200);
        $this->assertFalse(app(BookingLifecycle::class)->canCancel($booking->fresh(), true));
        $payment->refunds()->create(['amount_riyal' => 100, 'status' => 'succeeded']);
        $this->assertFalse(app(BookingLifecycle::class)->canCancel($booking->fresh(), true));
        $payment->refunds()->create(['amount_riyal' => 100, 'status' => 'succeeded']);
        $this->assertTrue(app(BookingLifecycle::class)->canCancel($booking->fresh(), true));
        $this->actingAs($actor, 'sanctum')->postJson('/api/v1/owner/bookings/'.$booking->id.'/cancel')
            ->assertOk()->assertJsonPath('booking_status', 'cancelled')->assertJsonPath('payment_status', 'refunded');
    }

    public function test_prolonged_gateway_pending_is_flagged_for_review_without_allowing_collection(): void
    {
        $gateway = $this->gateway();
        [$booking, $actor] = $this->reserve('period_access');
        $payment = app(PaymentService::class)->start($booking, 'en');
        $gateway->order = ['status' => 'pending', 'order_id' => 'processing'];
        $this->travel(76)->minutes();
        $payment = app(PaymentService::class)->check($payment);
        $this->assertTrue($payment->needs_review);
        $this->assertSame('pending', $payment->status);
        $this->actingAs($actor, 'sanctum')->postJson('/api/v1/owner/bookings/'.$booking->id.'/collect-payment', ['amount_riyal' => 200, 'idempotency_key' => (string) Str::uuid()])->assertUnprocessable();
    }

    #[DataProvider('kinds')]
    public function test_unfinished_manual_requests_expire_for_every_type(string $kind): void
    {
        [$booking] = $this->reserve($kind);
        $this->travel(2)->days();
        $this->assertSame('expired', app(BookingLifecycle::class)->status($booking->fresh()));
        app(BookingService::class)->expireHolds();
        $this->assertSame('expired', $booking->fresh()->status);
        $this->assertSame(1, $booking->statusHistory()->where('to_status', 'expired')->count());
        app(BookingService::class)->expireHolds();
        $this->assertSame(1, $booking->statusHistory()->where('to_status', 'expired')->count());
    }

    #[DataProvider('kinds')]
    public function test_late_success_is_reviewed_even_before_the_expiry_job_runs(string $kind): void
    {
        $gateway = $this->gateway();
        [$booking] = $this->reserve($kind, 'online');
        $payment = app(PaymentService::class)->start($booking, 'en');
        $this->travel(19)->minutes();
        $gateway->order = ['status' => 'paid', 'order_id' => 'late-before-job'];
        $this->assertTrue(app(PaymentService::class)->check($payment)->needs_review);
        $this->assertSame('pending', $booking->fresh()->status);
        $this->assertSame('expired', app(BookingLifecycle::class)->status($booking->fresh()));
    }

    public function test_period_access_can_be_used_again_on_the_next_riyadh_day(): void
    {
        [$booking, $actor] = $this->reserve('period_access', price: 0);
        app(BookingService::class)->confirmForOwner($booking, $actor);
        $admission = app(OwnerAdmissionService::class);
        $admission->confirm($actor, $booking->reference, $booking->place_id, (string) Str::uuid());
        $this->assertSame('already_checked_in', $admission->blocked($booking->fresh()));
        $this->travel(1)->days();
        $this->assertNull($admission->blocked($booking->fresh()));
        $admission->confirm($actor, $booking->reference, $booking->place_id, (string) Str::uuid());
        $this->assertDatabaseCount('check_ins', 2);
        $this->travel(31)->days();
        $this->assertSame('completed', app(BookingLifecycle::class)->status($booking->fresh()));
        $this->actingAs($booking->user, 'sanctum')->getJson('/api/v1/bookings?status=completed&per_page=1')->assertOk()->assertJsonPath('total', 1);
        app(BookingService::class)->expireHolds();
        $this->assertSame('completed', $booking->fresh()->status);
    }

    public function test_migration_preserves_existing_membership_qr_and_links_it_to_its_booking(): void
    {
        [$booking, $actor] = $this->reserve('period_access');
        app(BookingService::class)->confirmForOwner($booking, $actor);
        $code = app(BookingAccessService::class)->issue($booking->fresh())['code'];
        $migration = require database_path('migrations/2026_12_21_194400_unify_booking_lifecycle.php');
        DB::statement('SET CONSTRAINTS ALL IMMEDIATE');
        $migration->down();
        $this->assertNull($booking->packageBooking->customerPackage->accessPasses()->sole()->booking_id);
        $migration->up();
        $this->assertSame($code, app(BookingAccessService::class)->issue($booking->fresh())['code']);
        $this->assertSame($booking->id, $booking->accessPasses()->sole()->booking_id);
        $this->assertNotNull($booking->fresh()->pending_expires_at);
    }

    public function test_legacy_slot_deadline_filters_match_the_live_status(): void
    {
        [$booking] = $this->reserve('slot');
        $booking->update(['pending_expires_at' => null, 'created_at' => now()->subDays(2)]);
        $booking->slotBooking->update(['hold_expires_at' => now()->addMinutes(30)]);
        $this->assertSame('pending', app(BookingLifecycle::class)->status($booking->fresh()));
        $this->actingAs($booking->user, 'sanctum')->getJson('/api/v1/bookings?status=pending')->assertOk()->assertJsonPath('total', 1);
        $this->getJson('/api/v1/bookings?status=expired')->assertOk()->assertJsonPath('total', 0);
        $this->travel(31)->minutes();
        $this->getJson('/api/v1/bookings?status=pending')->assertJsonPath('total', 0);
        $this->getJson('/api/v1/bookings?status=expired')->assertJsonPath('total', 1)->assertJsonPath('data.0.booking_status', 'expired');
    }

    public function test_checkout_does_not_reopen_when_a_slot_hold_expires_before_the_checkout_session(): void
    {
        $this->gateway();
        [$booking] = $this->reserve('slot', 'online');
        $payment = app(PaymentService::class)->start($booking, 'en');
        $booking->slotBooking->update(['hold_expires_at' => now()->subMinute()]);
        $this->actingAs($booking->user, 'sanctum')->postJson('/api/v1/bookings/'.$booking->id.'/checkout')
            ->assertOk()->assertJsonPath('reference', $payment->idempotency_key)->assertJsonPath('checkout_url', null);
    }

    public function test_payment_history_distinguishes_processing_from_an_unpaid_balance(): void
    {
        $this->gateway();
        [$booking, $actor] = $this->reserve('period_access', 'online');
        $payment = app(PaymentService::class)->start($booking, 'en');
        $payment->update(['needs_review' => true]);
        $this->actingAs($actor, 'sanctum')->getJson('/api/v1/owner/bookings/'.$booking->id.'/payments?per_page=1')
            ->assertOk()->assertJsonPath('data.0.payment_status', 'processing')->assertJsonPath('data.0.needs_review', true)
            ->assertJsonMissingPath('data.0.gateway_mode')->assertJsonMissingPath('data.0.checkout_url');
    }

    public function test_review_eligibility_does_not_wait_for_the_expiry_job(): void
    {
        [$booking, $actor] = $this->reserve('period_access', price: 0);
        app(BookingService::class)->confirmForOwner($booking, $actor);
        app(OwnerAdmissionService::class)->confirm($actor, $booking->reference, $booking->place_id, (string) Str::uuid());
        $this->travel(31)->days();
        $this->assertSame('confirmed', $booking->fresh()->status);
        $this->actingAs($booking->user, 'sanctum')->getJson('/api/v1/places/'.$booking->place_id.'/review-bookings?per_page=1')
            ->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.booking_status', 'completed');
        $this->postJson('/api/v1/bookings/'.$booking->id.'/review', [
            'ratings' => ['overall' => 4, 'staff' => 4, 'cleanliness' => 4, 'facilities' => 4, 'value' => 4],
            'title' => 'Good visit', 'comment' => 'Enjoyed the visit', 'visit_date' => '2026-12-21', 'visit_type' => 'individual',
        ])->assertCreated();
        $this->assertSame('completed', $booking->fresh()->status);
    }

    public function test_dashboard_totals_use_the_effective_status_before_the_expiry_job(): void
    {
        [$booking, $actor] = $this->reserve('slot');
        app(BookingService::class)->confirmForOwner($booking, $actor);
        $this->travel(3)->hours();
        $this->assertSame('confirmed', $booking->fresh()->status);
        $this->actingAs($actor, 'sanctum')->getJson('/api/v1/owner/dashboard?date=2026-12-21')
            ->assertOk()->assertJsonPath('bookings.total', 0)->assertJsonPath('financial.confirmed_value_riyal', 0);
    }

    public function test_customers_cannot_collect_payments_or_confirm_bookings(): void
    {
        [$booking] = $this->reserve('period_access');
        $this->actingAs($booking->user, 'sanctum')->postJson('/api/v1/owner/bookings/'.$booking->id.'/collect-payment', ['amount_riyal' => 200, 'idempotency_key' => (string) Str::uuid()])->assertNotFound();
        $this->postJson('/api/v1/bookings/'.$booking->id.'/confirm')->assertForbidden();
        $this->assertSame(0, $booking->payments()->count());
    }
}

class LifecycleGateway implements PaymentGateway
{
    public ?array $order = null;

    public function checkout(Payment $payment, string $language): string
    {
        return 'https://checkout.example.test/'.$payment->id;
    }

    public function verifyCallback(Payment $payment, array $payload): void {}

    public function lookup(Payment $payment): ?array
    {
        return $this->order;
    }
}
