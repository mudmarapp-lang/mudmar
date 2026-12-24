<?php

namespace Tests\Feature;

use App\Filament\Resources\PackageResource\Pages\ManagePackage;
use App\Filament\Resources\UserResource\Pages\ManageUser;
use App\Jobs\CheckAssistantAlert;
use App\Jobs\DeliverCampaign;
use App\Jobs\SendBookingPush;
use App\Jobs\SendCampaign;
use App\Jobs\SendNoticeEmail;
use App\Jobs\SendReminder;
use App\Jobs\SendVenueNotice;
use App\Jobs\VerifyPaymentCallback;
use App\Mail\AppNotice;
use App\Models\Booking;
use App\Models\Category;
use App\Models\Organization;
use App\Models\OrganizationUser;
use App\Models\Package;
use App\Models\Place;
use App\Models\Resource;
use App\Models\User;
use App\Services\AvailabilityService;
use App\Services\BookingPayments;
use App\Services\BookingService;
use App\Services\FirebasePush;
use App\Services\NotificationDelivery;
use App\Services\ResourceScheduleService;
use Carbon\CarbonImmutable;
use Database\Seeders\FigmaDemoSeeder;
use Filament\Facades\Filament;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class BackendTest extends TestCase
{
    use RefreshDatabase;

    private function catalog(): array
    {
        $org = Organization::create(['name' => 'Owner', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Padel', 'slug' => (string) Str::uuid()]);
        $place = Place::create(['organization_id' => $org->id, 'category_id' => $category->id, 'name' => 'Court venue', 'slug' => (string) Str::uuid(), 'address' => 'Riyadh', 'booking_type' => 'both', 'status' => 'published']);
        $resource = Resource::create(['place_id' => $place->id, 'name' => 'Court 1']);
        foreach (range(0, 6) as $day) {
            $place->openingHours()->create(['weekday' => $day, 'opens_at' => '08:00', 'closes_at' => '23:00']);
            $resource->availabilityRules()->create(['weekday' => $day, 'starts_at' => '08:00', 'ends_at' => '23:00']);
            $resource->priceRules()->create(['weekday' => $day, 'starts_at' => '08:00', 'ends_at' => '23:00', 'duration_minutes' => 60, 'price_riyal' => 120]);
        }
        $resource->bookingOptions()->create(['duration_minutes' => 60]);
        $package = Package::create(['place_id' => $place->id, 'name' => 'Four sessions', 'price_riyal' => 420, 'benefit_type' => 'session_credits', 'validity_days' => 30, 'session_count' => 4, 'session_duration_minutes' => 60]);

        return [$place, $resource, $package];
    }

    private function start(): string
    {
        return CarbonImmutable::now('Asia/Riyadh')->addDay()->setTime(18, 0)->toIso8601String();
    }

    private function onlineCheckout(string $type, string $method = 'online'): array
    {
        config(['app.url' => 'https://api.example.test', 'payments.default' => 'geidea', 'payments.gateways.geidea.mode' => 'sandbox', 'payments.gateways.geidea.sandbox' => ['key' => 'merchant', 'password' => 'secret']]);
        Http::preventStrayRequests();
        Http::fake(['*/direct/session' => Http::response(['session' => ['id' => (string) Str::uuid()]])]);
        [, $resource,$package] = $this->catalog();
        Sanctum::actingAs(User::factory()->create());
        $payload = $type === 'slot' ? ['resource_id' => $resource->id, 'starts_at' => $this->start(), 'duration_minutes' => 60] : ['package_id' => $package->id];
        $id = $this->postJson('/api/v1/bookings', [...$payload, 'type' => $type, 'confirmation_method' => $method, 'idempotency_key' => 'online-checkout'])->assertCreated()->json('id');
        $session = $this->postJson("/api/v1/bookings/$id/checkout")->assertOk()->json();
        $this->postJson("/api/v1/bookings/$id/checkout")->assertJsonPath('checkout_url', $session['checkout_url']);
        Http::assertSentCount(1);

        return [$id, $session['reference']];
    }

    public function test_pending_package_can_switch_from_whatsapp_to_online(): void
    {
        [$id] = $this->onlineCheckout('package', 'whatsapp');
        $this->assertDatabaseHas('bookings', ['id' => $id, 'confirmation_method' => 'online', 'status' => 'pending']);
    }

    public function test_pending_slot_can_switch_from_arrival_to_online(): void
    {
        [$id] = $this->onlineCheckout('slot', 'pay_on_arrival');
        $this->assertDatabaseHas('bookings', ['id' => $id, 'confirmation_method' => 'online', 'status' => 'pending']);
    }

    public static function fallbackCases(): array
    {
        return [
            ['package', 'whatsapp', true], ['slot', 'pay_on_arrival', true],
            ['package', 'online', false], ['slot', 'online', false],
        ];
    }

    #[DataProvider('fallbackCases')]
    public function test_venue_can_confirm_after_unpaid_checkout(string $type, string $method, bool $closed): void
    {
        [$id, $reference] = $this->onlineCheckout($type, $method);
        $booking = Booking::findOrFail($id);
        $owner = User::factory()->create();
        OrganizationUser::create(['organization_id' => $booking->place->organization_id, 'user_id' => $owner->id, 'role' => 'owner', 'access_scope' => 'all']);
        $order = ['merchantReferenceId' => $reference, 'orderId' => (string) Str::uuid(), 'amount' => $booking->total_riyal, 'currency' => 'SAR', 'status' => 'Failed'];
        Http::fake(['*/direct/order*' => Http::response(['orders' => $closed ? [] : [$order]])]);
        $this->postJson("/api/v1/payments/$reference/check", ['closed' => $closed])->assertOk()->assertJsonPath('status', 'failed');
        $this->assertSame($method === 'whatsapp' ? 'whatsapp' : 'pay_on_arrival', $booking->refresh()->confirmation_method);
        Sanctum::actingAs($owner);
        $this->getJson("/api/v1/owner/bookings/$id")->assertOk()->assertJsonPath('can_confirm', true);
        $this->postJson("/api/v1/owner/bookings/$id/confirm")->assertOk()->assertJsonPath('status', 'confirmed');
        $this->assertDatabaseCount('customer_packages', $type === 'package' ? 1 : 0);
    }

    public function test_closing_during_processing_does_not_release_booking(): void
    {
        [$id, $reference] = $this->onlineCheckout('package');
        $order = ['merchantReferenceId' => $reference, 'orderId' => (string) Str::uuid(), 'amount' => 420, 'currency' => 'SAR', 'status' => 'Pending'];
        Http::fake(['*/direct/order*' => Http::sequence()->push(['orders' => [$order]])->push(['orders' => []])]);
        for ($i = 0; $i < 2; $i++) {
            $this->postJson("/api/v1/payments/$reference/check", ['closed' => true])->assertJsonPath('status', 'pending');
        }
        $this->assertDatabaseHas('bookings', ['id' => $id, 'confirmation_method' => 'online']);
    }

    public function test_verified_callback_survives_lookup_outage_and_duplicate_delivery(): void
    {
        Queue::fake([VerifyPaymentCallback::class, SendBookingPush::class]);
        [$id, $reference] = $this->onlineCheckout('package');
        $orderId = (string) Str::uuid();
        $order = ['merchantReferenceId' => $reference, 'orderId' => $orderId, 'amount' => 420, 'currency' => 'SAR', 'status' => 'Success', 'detailedStatus' => 'Paid'];
        $signature = base64_encode(hash_hmac('sha256', "merchant420.00SAR{$orderId}Success{$reference}2026-12-21", 'secret', true));
        $payload = ['order' => $order, 'timeStamp' => '2026-12-21', 'signature' => $signature];
        $path = "/api/v1/payments/$reference";
        Http::fake(['*/direct/order*' => Http::sequence()->pushFailedConnection()->push([], 503)->push(['orders' => [$order]])]);

        $this->postJson("$path/callback", $payload)->assertNoContent();
        $this->postJson("$path/callback", $payload)->assertNoContent();
        Queue::assertPushed(VerifyPaymentCallback::class, 1);
        $this->postJson("$path/check", ['closed' => true])->assertOk()->assertJsonPath('status', 'pending')->assertJsonPath('retryable', false);
        $job = Queue::pushed(VerifyPaymentCallback::class)->first();
        try {
            app()->call([$job, 'handle']);
            $this->fail('Expected a retryable lookup failure');
        } catch (\RuntimeException $e) {
            $this->assertSame('Payment lookup temporarily unavailable.', $e->getMessage());
        }
        $this->assertDatabaseHas('payment_webhook_events', ['processed_at' => null]);
        $this->assertDatabaseHas('payments', ['booking_id' => $id, 'status' => 'pending']);
        Queue::assertNotPushed(SendBookingPush::class);
        $this->travel(2)->minutes();
        $this->artisan('mudmar:reconcile-payments')->assertSuccessful();
        app()->call([$job, 'handle']);
        $this->assertDatabaseMissing('payment_webhook_events', ['processed_at' => null]);
        $this->assertDatabaseHas('bookings', ['id' => $id, 'status' => 'confirmed']);
        $this->assertDatabaseCount('customer_packages', 1);
        Queue::assertPushed(SendBookingPush::class, 2);
    }

    public function test_signed_callback_activates_package_once_after_server_verification(): void
    {
        Queue::fake([SendBookingPush::class]);
        [$id,$reference] = $this->onlineCheckout('package');
        $orderId = (string) Str::uuid();
        $order = ['merchantReferenceId' => $reference, 'orderId' => $orderId, 'amount' => 420, 'currency' => 'SAR', 'status' => 'Success', 'detailedStatus' => 'Paid'];
        $path = "/api/v1/payments/$reference";
        $payload = ['order' => $order, 'timeStamp' => '2026-12-21', 'signature' => 'invalid'];
        $this->postJson("$path/callback", $payload)->assertForbidden();
        $this->assertDatabaseCount('customer_packages', 0);
        Http::fake(['*/direct/order*' => Http::response(['orders' => [$order]])]);
        $payload['signature'] = base64_encode(hash_hmac('sha256', "merchant420.00SAR{$orderId}Success{$reference}2026-12-21", 'secret', true));
        $this->postJson("$path/callback", $payload)->assertNoContent();
        $this->postJson("$path/callback", $payload)->assertNoContent();
        $this->postJson("$path/check")->assertOk()->assertJsonPath('confirmed', true);
        $this->assertDatabaseHas('bookings', ['id' => $id, 'status' => 'confirmed']);
        $this->assertDatabaseCount('customer_packages', 1);
        Queue::assertPushed(SendBookingPush::class, 2);
        $booking = Booking::findOrFail($id);
        $sender = $this->mock(FirebasePush::class);
        foreach (['paid' => 'تم الدفع بنجاح', 'confirmed' => 'تم تأكيد الحجز'] as $event => $title) {
            $jobs = Queue::pushed(SendBookingPush::class, fn ($job) => $job->bookingId === $id && $job->event === $event);
            $this->assertCount(1, $jobs);
            $sender->shouldReceive('send')->once()->withArgs(fn ($user, $heading, $body, $bookingId) => $bookingId === $id && $user->id === $booking->user_id && $heading === $title && str_contains($body, 'Court venue'))->andReturn(1);
            $jobs->first()->handle($sender);
            (clone $jobs->first())->handle($sender);
        }
        $this->assertDatabaseCount('payment_webhook_events', 1);
        $this->assertDatabaseCount('payments', 1);
    }

    public function test_slot_return_needs_matching_paid_order_and_retries_after_decline(): void
    {
        [$id,$reference] = $this->onlineCheckout('slot');
        $order = ['merchantReferenceId' => $reference, 'orderId' => (string) Str::uuid(), 'amount' => 120, 'currency' => 'SAR', 'status' => 'Success', 'detailedStatus' => 'Paid'];
        $path = "/api/v1/payments/$reference";
        $this->get("$path/return?status=Success")->assertNoContent();
        $responses = Http::sequence()->push(['orders' => [[...$order, 'amount' => 1]]])->push(['orders' => [[...$order, 'status' => 'Failed', 'detailedStatus' => 'OrderFailed']]]);
        Http::fake(['*/direct/order*' => $responses]);
        $this->postJson("$path/check")->assertStatus(502);
        Mail::fake();
        $this->postJson("$path/check")->assertJsonPath('status', 'failed');
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->heading === 'لم تتم عملية الدفع');
        $this->assertDatabaseHas('bookings', ['id' => $id, 'status' => 'pending']);
        $retry = $this->postJson("/api/v1/bookings/$id/checkout")->assertOk()->json('reference');
        $this->assertNotSame($reference, $retry);
        $responses->push(['orders' => [[...$order, 'merchantReferenceId' => $retry, 'orderId' => (string) Str::uuid()]]]);
        $this->postJson("/api/v1/payments/$retry/check")->assertJsonPath('confirmed', true);
        $this->assertDatabaseHas('payments', ['booking_id' => $id, 'status' => 'paid', 'provider' => 'geidea']);
        $this->assertDatabaseCount('payments', 2);
    }

    public function test_reconciliation_recovers_paid_slot_before_release_without_app_or_callback(): void
    {
        [$id,$reference] = $this->onlineCheckout('slot');
        $this->travel(16)->minutes();
        $this->assertSame(0, app(BookingService::class)->expireHolds());
        Http::fake(['*/direct/order*' => Http::response(['orders' => [[
            'merchantReferenceId' => $reference, 'orderId' => (string) Str::uuid(), 'amount' => 120,
            'currency' => 'SAR', 'status' => 'Success', 'detailedStatus' => 'Paid',
        ]]])]);
        $this->artisan('mudmar:reconcile-payments')->assertSuccessful();
        $this->assertDatabaseHas('bookings', ['id' => $id, 'status' => 'confirmed']);
        $this->assertDatabaseHas('payments', ['booking_id' => $id, 'status' => 'paid', 'needs_review' => false]);
    }

    public function test_late_payment_after_release_is_flagged_for_review_and_cannot_reactivate_slot(): void
    {
        [$id,$reference] = $this->onlineCheckout('slot');
        Queue::fake([SendBookingPush::class]);
        $this->travel(20)->minutes();
        $this->assertSame(1, app(BookingService::class)->expireHolds());
        Http::fake(['*/direct/order*' => Http::response(['orders' => [[
            'merchantReferenceId' => $reference, 'orderId' => (string) Str::uuid(), 'amount' => 120,
            'currency' => 'SAR', 'status' => 'Success', 'detailedStatus' => 'Paid',
        ]]])]);
        $this->postJson("/api/v1/payments/$reference/check")->assertJsonPath('status', 'review');
        $this->assertDatabaseHas('bookings', ['id' => $id, 'status' => 'expired']);
        Queue::assertPushed(SendBookingPush::class, 2);
        Queue::assertNotPushed(SendBookingPush::class, fn ($job) => $job->event === 'confirmed');
        $sender = $this->mock(FirebasePush::class);
        $sender->shouldReceive('send')->once()->withArgs(fn ($user, $title, $body, $bookingId) => $bookingId === $id && $title === 'الدفعة قيد المراجعة')->andReturn(1);
        Queue::pushed(SendBookingPush::class)->first(fn ($job) => $job->event === 'paid')->handle($sender);
        $this->assertDatabaseHas('payments', ['booking_id' => $id, 'status' => 'paid', 'needs_review' => true]);
    }

    public function test_riyal_amounts_are_integers_and_fractional_input_is_rejected(): void
    {
        [,, $package] = $this->catalog();
        $this->assertSame(420, $package->fresh()->price_riyal);
        foreach ([120.5, '120.5', -1] as $value) {
            try {
                $package->price_riyal = $value;
                $this->fail('Fractional or negative amount accepted');
            } catch (\InvalidArgumentException) {
                $this->assertTrue(true);
            }
        }
        $this->assertSame('Asia/Riyadh', config('app.timezone'));
        $this->assertSame('Asia/Riyadh', DB::selectOne('SHOW timezone')->TimeZone);
    }

    public function test_slot_booking_confirms_and_cancels_without_duplicate_payments(): void
    {
        [$place,$resource] = $this->catalog();
        $user = User::factory()->create();
        Sanctum::actingAs($user);
        $payload = ['type' => 'slot', 'resource_id' => $resource->id, 'starts_at' => $this->start(), 'duration_minutes' => 60, 'idempotency_key' => 'slot-key-123'];
        $this->postJson('/api/v1/bookings', [...$payload, 'expected_price_riyal' => 100])
            ->assertUnprocessable()->assertJsonValidationErrors('expected_price_riyal');
        $this->assertDatabaseCount('bookings', 0);
        $payload['expected_price_riyal'] = 120;
        $booking = $this->postJson('/api/v1/bookings', $payload)->assertCreated()
            ->assertJsonPath('total_riyal', 120)->assertJsonPath('status', 'pending')->json('id');
        $this->postJson('/api/v1/bookings', $payload)->assertCreated()->assertJsonPath('id', $booking);
        $this->postJson("/api/v1/bookings/$booking/confirm")->assertForbidden();
        $this->postJson("/api/v1/owner/bookings/$booking/confirm")->assertNotFound();
        $this->assertDatabaseCount('payments', 0);

        $owner = User::factory()->create();
        OrganizationUser::create(['organization_id' => $place->organization_id, 'user_id' => $owner->id, 'role' => 'owner', 'access_scope' => 'all']);
        Sanctum::actingAs($owner);
        $this->travel(1)->hour();
        $this->getJson("/api/v1/owner/bookings/$booking")->assertOk()->assertJsonPath('can_confirm', true);
        $this->postJson("/api/v1/owner/bookings/$booking/confirm")->assertOk()->assertJsonPath('status', 'confirmed');
        $this->postJson("/api/v1/owner/bookings/$booking/confirm")->assertOk();
        $this->assertDatabaseCount('payments', 1);
        $this->assertDatabaseHas('payments', ['booking_id' => $booking, 'provider' => 'pay_on_arrival', 'status' => 'pending']);

        Sanctum::actingAs($user);
        $this->postJson("/api/v1/bookings/$booking/cancel")->assertOk()->assertJsonPath('status', 'cancelled');
        $this->assertFalse(Booking::find($booking)->slotBooking->blocks_availability);
        DB::statement('SET CONSTRAINTS ALL IMMEDIATE');
    }

    public function test_overlaps_are_rejected_and_adjacent_bookings_are_allowed(): void
    {
        [,$resource] = $this->catalog();
        $user = User::factory()->create();
        $service = app(BookingService::class);
        $service->reserveSlot($user, $resource->id, $this->start(), 60, 'first-key');
        try {
            $service->reserveSlot($user, $resource->id, $this->start(), 60, 'second-key');
            $this->fail('Overlap accepted');
        } catch (ValidationException) {
            $this->assertDatabaseCount('bookings', 1);
        }
        $service->reserveSlot($user, $resource->id, CarbonImmutable::parse($this->start())->addHour()->toIso8601String(), 60, 'third-key');
        $this->assertDatabaseCount('slot_bookings', 2);
    }

    public function test_expired_holds_are_released_before_a_new_reservation(): void
    {
        [,$resource] = $this->catalog();
        $user = User::factory()->create();
        $service = app(BookingService::class);
        $old = $service->reserveSlot($user, $resource->id, $this->start(), 60, 'old-hold');
        $old->slotBooking->update(['hold_expires_at' => now()->subMinute()]);
        $service->reserveSlot($user, $resource->id, $this->start(), 60, 'new-hold');
        $this->assertSame('expired', $old->fresh()->status);
    }

    public function test_booking_push_waits_for_commit_and_skips_duplicates_and_stale_confirmation(): void
    {
        Queue::fake([SendBookingPush::class]);
        [,, $package] = $this->catalog();
        $user = User::factory()->create();
        $admin = User::factory()->create(['is_admin' => true]);
        $service = app(BookingService::class);
        $booking = $service->purchasePackage($user, $package->id, 'booking-push');
        DB::beginTransaction();
        $service->confirm($booking, $admin);
        Queue::assertNotPushed(SendBookingPush::class);
        DB::rollBack();
        Queue::assertNotPushed(SendBookingPush::class);
        $service->confirm($booking, $admin);
        $service->confirm($booking, $admin);
        $service->cancel($booking, $user);
        $service->cancel($booking, $user);
        Queue::assertPushed(SendBookingPush::class, 2);
        $sender = $this->mock(FirebasePush::class);
        $sender->shouldReceive('send')->once()->withArgs(fn ($recipient, $title, $body, $bookingId) => $bookingId === $booking->id && $recipient->is($user) && $title === 'تم إلغاء الحجز')->andReturn(1);
        foreach (Queue::pushed(SendBookingPush::class) as $job) {
            $job->handle($sender);
        }
    }

    public function test_package_purchase_snapshots_price_and_activates_once(): void
    {
        [,, $package] = $this->catalog();
        $user = User::factory()->create();
        $service = app(BookingService::class);
        $booking = $service->purchasePackage($user, $package->id, 'package-key');
        $admin = User::factory()->create(['is_admin' => true]);
        $package->update(['price_riyal' => 500, 'name' => 'New name']);
        $service->confirm($booking, $admin);
        $service->confirm($booking, $admin);
        $this->assertSame(420, $booking->fresh()->total_riyal);
        $this->assertSame('Four sessions', $booking->packageBooking->name_snapshot);
        $this->assertDatabaseCount('customer_packages', 1);
        $this->assertDatabaseHas('customer_packages', ['remaining_sessions' => 4]);
        DB::statement('SET CONSTRAINTS ALL IMMEDIATE');
    }

    public function test_customer_cannot_read_or_confirm_another_customers_booking(): void
    {
        [,$resource] = $this->catalog();
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $booking = app(BookingService::class)->reserveSlot($owner, $resource->id, $this->start(), 60, 'owner-key');
        Sanctum::actingAs($other);
        $this->getJson('/api/v1/bookings/'.$booking->id)->assertForbidden();
        $this->postJson('/api/v1/bookings/'.$booking->id.'/confirm')->assertForbidden();
        $this->getJson('/api/v1/bookings')->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_availability_uses_riyadh_time_and_holiday_closures(): void
    {
        [,$resource] = $this->catalog();
        $date = CarbonImmutable::parse($this->start())->toDateString();
        $slots = app(AvailabilityService::class)->slots($resource, $date, 60);
        $this->assertNotEmpty($slots);
        $this->assertStringEndsWith('+03:00', $slots[0]['starts_at']);
        $resource->availabilityExceptions()->create(['date' => $date, 'is_closed' => true]);
        $this->assertSame([], app(AvailabilityService::class)->slots($resource, $date, 60));
    }

    public function test_registration_cannot_grant_admin_access(): void
    {
        $this->app->instance('env', 'local');
        config(['sms.default' => 'local']);
        $phone = '0512345678';

        $challenge = $this->postJson('/api/v1/register', [
            'name' => 'Customer',
            'phone' => $phone,
            'is_admin' => true,
        ])->assertCreated()->json('challenge');

        $this->postJson('/api/v1/verify-phone', [
            'challenge' => $challenge,
            'code' => '111111',
            'is_admin' => true,
        ])->assertOk();

        $this->assertFalse(User::where('phone', $phone)->firstOrFail()->is_admin);
    }

    public function test_admin_panel_rejects_customers_and_renders_every_resource_for_admin(): void
    {
        $customer = User::factory()->create();
        $this->actingAs($customer)->get('/admin')->assertForbidden();
        $admin = User::factory()->create();
        $admin->forceFill(['is_admin' => true])->save();
        $this->actingAs($admin);
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $this->get('/admin')->assertOk();
        foreach (Filament::getPanel('admin')->getResources() as $resource) {
            $this->get($resource::getUrl('index'))->assertOk();
        }
    }

    public function test_database_rejects_booking_without_matching_detail(): void
    {
        [$place] = $this->catalog();
        $user = User::factory()->create();
        try {
            DB::transaction(function () use ($place, $user) {
                Booking::create(['reference' => (string) Str::uuid(), 'user_id' => $user->id, 'place_id' => $place->id, 'type' => 'slot', 'subtotal_riyal' => 120, 'total_riyal' => 120, 'idempotency_key' => 'invalid-key']);
                DB::statement('SET CONSTRAINTS ALL IMMEDIATE');
            });
            $this->fail('Missing detail accepted');
        } catch (QueryException $e) {
            $this->assertSame('23514', $e->getCode());
        }
    }

    public function test_admin_can_create_a_package_and_cannot_submit_halalas(): void
    {
        [$place] = $this->catalog();
        $admin = User::factory()->create();
        $admin->forceFill(['is_admin' => true])->save();
        $this->actingAs($admin);
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $data = ['place_id' => $place->id, 'name' => 'Monthly access', 'price_riyal' => 299,
            'benefit_type' => 'period_access', 'validity_days' => 30, 'is_active' => true];
        Livewire::test(ManagePackage::class)
            ->callAction('create', data: $data)->assertHasNoActionErrors();
        $this->assertDatabaseHas('packages', ['name' => 'Monthly access', 'price_riyal' => 299]);
        $data['name'] = 'Invalid fractional price';
        $data['price_riyal'] = '299.50';
        Livewire::test(ManagePackage::class)
            ->callAction('create', data: $data)->assertHasActionErrors(['price_riyal']);
        $this->assertDatabaseMissing('packages', ['name' => 'Invalid fractional price']);
    }

    public function test_published_catalog_hides_drafts_and_exposes_same_detail_relations(): void
    {
        [$place] = $this->catalog();
        $this->getJson('/api/v1/places/'.$place->id)->assertOk()
            ->assertJsonStructure(['category', 'images', 'amenities', 'opening_hours', 'packages', 'resources', 'reviews'])
            ->assertJsonPath('timezone', 'Asia/Riyadh');
        $place->update(['status' => 'draft']);
        $this->getJson('/api/v1/places/'.$place->id)->assertNotFound();
        $this->getJson('/api/v1/places')->assertJsonCount(0, 'data');
    }

    public function test_figma_samples_cover_all_categories_and_seed_without_duplicates(): void
    {
        $this->seed(FigmaDemoSeeder::class);
        $counts = [Place::count(), Package::count(), Resource::count(), Booking::count()];
        $this->seed(FigmaDemoSeeder::class);
        $this->assertSame($counts, [Place::count(), Package::count(), Resource::count(), Booking::count()]);
        $this->assertSame(15, Place::count());
        $this->assertSame(6, Place::distinct()->count('category_id'));
        $gym = Place::where('slug', 'figma-fitness-time-yasmin')->firstOrFail();
        $this->assertSame([299, 799, 2499], $gym->packages()->orderBy('price_riyal')->pluck('price_riyal')->all());
        $padel = Place::where('slug', 'demo-padel-yasmin')->firstOrFail();
        $this->assertSame([420, 780], $padel->packages()->orderBy('price_riyal')->pluck('price_riyal')->all());
        $resource = $padel->resources()->where('name', 'الملعب ٢')->firstOrFail();
        $slots = app(AvailabilityService::class)->slots($resource, now('Asia/Riyadh')->addDay()->toDateString(), 60);
        $selected = collect($slots)->first(fn ($s) => str_contains($s['starts_at'], 'T18:00:00'));
        $this->assertFalse($selected['available']);
        $this->assertSame(120, $selected['price_riyal']);
        $evening = collect($slots)->first(fn ($s) => str_contains($s['starts_at'], 'T19:00:00'));
        $this->assertSame(150, $evening['price_riyal']);
        DB::statement('SET CONSTRAINTS ALL IMMEDIATE');
    }

    public function test_arabic_is_default_and_admin_renders_rtl_with_localized_resources(): void
    {
        $this->assertSame('ar', config('app.locale'));
        $this->get('/admin/login')->assertOk()->assertSee('dir="rtl"', false)->assertSee('lang="ar"', false)->assertSee('تسجيل الدخول');
        $this->get('/admin/login?lang=en')->assertOk()->assertSee('dir="ltr"', false)->assertSee('lang="en"', false);
        $this->get('/admin/login?lang=ar')->assertOk()->assertSee('dir="rtl"', false);
        $this->seed(FigmaDemoSeeder::class);
        $admin = User::factory()->create();
        $admin->forceFill(['is_admin' => true])->save();
        $this->actingAs($admin);
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $this->get('/admin/places')->assertOk()->assertSee('الأماكن الرياضية');
        $this->get('/admin/packages')->assertOk()->assertSee('السعر بالريال');
        $this->get('/admin/bookings')->assertOk()->assertSee('مؤكد');
        $this->get('/admin/place-images')->assertOk();
    }

    public function test_availability_endpoint_pages_slots_and_preserves_date_and_duration(): void
    {
        [, $resource] = $this->catalog();
        $date = CarbonImmutable::now('Asia/Riyadh')->addDay()->toDateString();
        $url = '/api/v1/resources/'.$resource->id.'/availability?date='.$date.'&duration_minutes=60&per_page=2';
        $first = $this->getJson($url)->assertOk()->assertJsonCount(2, 'data')->assertJsonCount(2, 'slots')->assertJsonPath('timezone', 'Asia/Riyadh');
        $this->assertStringContainsString('duration_minutes=60', $first->json('next_page_url'));
        $second = $this->getJson($first->json('next_page_url'))->assertOk()->assertJsonPath('current_page', 2);
        $this->assertNotSame($first->json('data.0.starts_at'), $second->json('data.0.starts_at'));
        $this->getJson($url.'&page=0')->assertUnprocessable();
        $this->getJson($url.'&per_page=51')->assertUnprocessable();
    }

    public function test_assistant_returns_live_quotes_and_alternatives_without_availability_watches(): void
    {
        $this->freezeTime();
        [$place,$resource] = $this->catalog();
        $place->update(['latitude' => 24.7, 'longitude' => 46.6]);
        Sanctum::actingAs($user = User::factory()->create()->refresh());
        $filters = ['booking_type' => 'slots', 'sort' => 'price', 'slot_date' => substr($this->start(), 0, 10), 'slot_time' => '18:00', 'duration_minutes' => 60, 'latitude' => 24.7, 'longitude' => 46.6, 'radius_km' => 10, 'slot_budget' => 120];
        $url = '/api/v1/ai/search';
        $this->postJson($url, [...$filters, 'per_page' => 11])->assertUnprocessable();
        $this->postJson($url, $filters)->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.slot_preview.0.price_riyal', 120)->assertJsonPath('data.0.slot_preview.0.resource_id', $resource->id);
        $this->postJson($url, [...$filters, 'slot_budget' => 99])->assertJsonPath('total', 0)->assertJsonPath('alternatives.slot_budget.value', 120);
        $booking = app(BookingService::class)->reserveSlot($user, $resource->id, $this->start(), 60, 'hold-court');
        $this->postJson($url, $filters)->assertJsonPath('total', 0)->assertJsonPath('alternatives.slot_time.total', 1)->assertJsonMissingPath('watch');
        $this->postJson('/api/v1/ai/alerts', ['watch' => 'legacy'])->assertUnprocessable();
        $this->assertDatabaseCount('assistant_alerts', 0);
        app(BookingService::class)->cancel($booking, $user);
        $this->postJson($url, $filters)->assertJsonPath('total', 1);
        $resource->availabilityExceptions()->create(['date' => $filters['slot_date'], 'is_closed' => true]);
        $this->postJson($url, $filters)->assertJsonPath('total', 0);
    }

    public function test_reminder_requires_own_upcoming_booking_and_fires_once_at_requested_time(): void
    {
        $this->freezeTime();
        [$place,$resource] = $this->catalog();
        $user = User::factory()->create()->refresh();
        $owner = User::factory()->create()->refresh();
        OrganizationUser::create(['organization_id' => $place->organization_id, 'user_id' => $owner->id, 'role' => 'owner', 'access_scope' => 'all']);
        $booking = app(BookingService::class)->reserveSlot($user, $resource->id, $this->start(), 60, 'remind-court');
        Sanctum::actingAs($owner);
        $this->postJson("/api/v1/owner/bookings/$booking->id/confirm")->assertOk();
        $data = ['booking_id' => $booking->id, 'minutes' => 60];
        $this->postJson('/api/v1/ai/alerts', $data)->assertNotFound();
        Sanctum::actingAs($user);
        $this->getJson('/api/v1/bookings?status=upcoming')->assertJsonPath('data.0.id', $booking->id);
        $this->getJson('/api/v1/bookings?status=repeat')->assertJsonPath('data.0.slot_booking.resource_id', $resource->id);
        $this->postJson('/api/v1/ai/alerts', $data)->assertOk();
        $this->postJson('/api/v1/ai/alerts', $data)->assertOk();
        $id = $this->getJson('/api/v1/ai/alerts')->assertJsonPath('total', 1)->json('data.0.id');
        $push = $this->mock(FirebasePush::class);
        $push->shouldReceive('send')->once()->withArgs(fn ($recipient, $title, $body, $id) => $recipient->is($user) && $id === $booking->id && str_contains($body, '18:00'))->andReturn(1);
        CheckAssistantAlert::dispatchSync($id);
        $this->assertDatabaseCount('assistant_alerts', 1);
        $this->travelTo(CarbonImmutable::parse($this->start())->subHour());
        SendReminder::due();
        $this->assertNull($booking->fresh()->reminded_at);
        CheckAssistantAlert::dispatchSync($id);
        SendReminder::due();
        CheckAssistantAlert::dispatchSync($id);
        $this->assertDatabaseCount('assistant_alerts', 0);
    }

    public function test_court_ranking_and_pagination_keep_availability_and_distance_constraints(): void
    {
        $this->freezeTime();
        Sanctum::actingAs(User::factory()->create());
        [$near] = $this->catalog();
        [$far,$resource] = $this->catalog();
        [$outside] = $this->catalog();
        $near->update(['latitude' => 24.7, 'longitude' => 46.6]);
        $far->update(['latitude' => 24.72, 'longitude' => 46.6]);
        $outside->update(['latitude' => 24.95, 'longitude' => 46.6]);
        $date = substr($this->start(), 0, 10);
        $resource->priceRules()->update(['price_riyal' => 90]);
        $resource->availabilityExceptions()->create(['date' => $date, 'starts_at' => '10:00', 'ends_at' => '19:00', 'is_closed' => false]);
        $filters = ['booking_type' => 'slots', 'sort' => 'best', 'slot_date' => $date, 'duration_minutes' => 60, 'latitude' => 24.7, 'longitude' => 46.6, 'radius_km' => 10, 'per_page' => 1];
        $url = '/api/v1/ai/search';
        $this->postJson($url, $filters)->assertOk()->assertJsonPath('total', 2)->assertJsonPath('data.0.id', $near->id)->assertJsonCount(3, 'data.0.slot_preview');
        $this->postJson($url, [...$filters, 'page' => 2])->assertJsonPath('data.0.id', $far->id)->assertJsonPath('next_page_url', null);
        $this->postJson($url, [...$filters, 'sort' => 'earliest'])->assertJsonPath('data.0.id', $near->id);
        $this->postJson($url, [...$filters, 'sort' => 'price'])->assertJsonPath('data.0.id', $far->id);
        $this->postJson($url, [...$filters, 'slot_time' => '09:00', 'slot_budget' => 100])->assertJsonPath('total', 0)->assertJsonPath('alternatives.slot_time.total', 1);
        $this->postJson($url, [...$filters, 'slot_time' => '09:15'])->assertJsonPath('total', 0);
        $this->postJson($url, [...$filters, 'radius_km' => 16])->assertUnprocessable();
    }

    public function test_booking_request_uses_current_customer_and_owner_languages_and_email_preferences(): void
    {
        Mail::fake();
        [$place,, $package] = $this->catalog();
        $user = User::factory()->create(['app_notifications' => false]);
        $owner = User::factory()->create(['owner_notification_locale' => 'ar']);
        $staff = User::factory()->create();
        foreach (['owner' => $owner, 'staff' => $staff] as $role => $member) {
            OrganizationUser::create(['organization_id' => $place->organization_id, 'user_id' => $member->id, 'role' => $role, 'access_scope' => 'all']);
        }
        $push = $this->mock(FirebasePush::class);
        $push->shouldNotReceive('send');
        $push->shouldReceive('sendOwner')->once()->withArgs(fn ($recipient, $title) => $recipient->is($owner) && $title === 'حجز جديد')->andReturn(1);
        Sanctum::actingAs($user);
        $this->withHeader('Accept-Language', 'en')->getJson('/api/v1/me')->assertOk();
        app(BookingService::class)->purchasePackage($user, $package->id, 'request');
        app(BookingService::class)->purchasePackage($user, $package->id, 'request');
        Mail::assertSent(AppNotice::class, 2);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->hasTo($user->email) && $mail->heading === 'Booking request received' && str_contains($mail->render(), 'lang="en" dir="ltr"'));
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->hasTo($owner->email) && $mail->heading === 'حجز جديد');
    }

    public function test_automatic_reminders_are_sent_once_for_upcoming_slots_and_expiring_packages(): void
    {
        $this->freezeTime();
        [, $resource, $package] = $this->catalog();
        $user = User::factory()->create(['notification_locale' => 'en']);
        $admin = User::factory()->create(['is_admin' => true]);
        $service = app(BookingService::class);
        $slot = $service->reserveSlot($user, $resource->id, $this->start(), 60, 'auto-remind');
        $service->confirm($slot, $admin);
        $booking = $service->purchasePackage($user, $package->id, 'expiring');
        $service->confirm($booking, $admin);
        Mail::fake();
        SendReminder::due();
        Mail::assertNothingSent();
        $this->travelTo($slot->slotBooking->starts_at->copy()->subHour());
        SendReminder::due();
        SendReminder::due();
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->heading === 'Booking reminder' && str_contains($mail->contentText, '18:00'));
        $this->travelTo($booking->fresh()->packageBooking->customerPackage->expires_at->copy()->subDay());
        SendReminder::due();
        SendReminder::due();
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->heading === 'Membership ending soon');
        Mail::assertSent(AppNotice::class, 2);
    }

    public function test_price_updates_and_schedule_replacements_never_queue_promotions(): void
    {
        [$place, $resource, $package] = $this->catalog();
        User::factory()->create()->favorites()->create(['place_id' => $place->id]);
        $this->actingAs(User::factory()->create(['is_admin' => true]));
        Queue::fake([SendCampaign::class, DeliverCampaign::class]);
        $package->update(['price_riyal' => 380]);
        $resource->priceRules()->firstOrFail()->update(['price_riyal' => 130]);
        app(ResourceScheduleService::class)->save($resource, [
            'weekdays' => [0, 1], 'opens_at' => '08:00', 'closes_at' => '23:00',
            'durations' => [60], 'price_60' => 100,
        ]);
        Queue::assertNotPushed(SendCampaign::class);
        Queue::assertNotPushed(DeliverCampaign::class);
    }

    public function test_favorite_campaign_respects_recipient_scope_and_escapes_html(): void
    {
        Mail::fake();
        [$place] = $this->catalog();
        $user = User::factory()->create(['notification_locale' => 'en']);
        $disabled = User::factory()->create(['email_notifications' => false, 'app_notifications' => false]);
        User::factory()->create();
        foreach ([$user, $disabled] as $customer) {
            $customer->favorites()->create(['place_id' => $place->id]);
        }
        SendCampaign::dispatchSync($place->id, ['title_en' => 'Offer', 'body_en' => '<b>Save</b>', 'title_ar' => 'عرض', 'body_ar' => 'خصم']);
        Mail::assertSent(AppNotice::class, 1);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->hasTo($user->email) && str_contains($mail->render(), '&lt;b&gt;Save&lt;/b&gt;'));
    }

    public function test_refund_notifies_only_on_success_and_review_request_follows_completion(): void
    {
        [,, $package] = $this->catalog();
        $user = User::factory()->create(['notification_locale' => 'en']);
        $admin = User::factory()->create(['is_admin' => true]);
        $booking = app(BookingService::class)->purchasePackage($user, $package->id, 'refund');
        app(BookingService::class)->confirm($booking, $admin);
        $payment = app(BookingPayments::class)->collect($booking, $admin, (string) Str::uuid(), 420);
        Mail::fake();
        $refund = $payment->refunds()->create(['amount_riyal' => 50, 'status' => 'pending']);
        Mail::assertNothingSent();
        $refund->update(['status' => 'succeeded']);
        $refund->update(['reason' => 'Correction']);
        Mail::assertSent(AppNotice::class, 1);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->heading === 'Refund processed' && str_contains($mail->contentText, 'SAR 50'));
        $booking->fresh()->packageBooking->customerPackage->update(['remaining_sessions' => 0]);
        app(BookingService::class)->finishIfDue($booking->fresh());
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->heading === 'How was your visit?');
    }

    public function test_admin_broadcast_requires_both_languages_and_sends_each_customer_one_version(): void
    {
        Mail::fake();
        $this->actingAs(User::factory()->create(['is_admin' => true]));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $english = User::factory()->create(['notification_locale' => 'en']);
        $arabic = User::factory()->create(['notification_locale' => 'ar']);
        User::factory()->create(['email' => null, 'email_verified_at' => null]);
        $form = Livewire::test(ManageUser::class);
        $data = ['audience' => 'all', 'title_en' => 'Offer', 'body_en' => 'Save today'];
        $form->callAction('broadcast', data: $data)->assertHasActionErrors(['title_ar', 'body_ar']);
        Mail::assertNothingSent();
        Livewire::test(ManageUser::class)->callAction('broadcast', data: $data + ['title_ar' => 'عرض', 'body_ar' => 'خصم اليوم'])->assertHasNoActionErrors();
        Mail::assertSent(AppNotice::class, 2);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->hasTo($english->email) && $mail->heading === 'Offer');
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->hasTo($arabic->email) && $mail->heading === 'عرض');
    }

    private function offer(): array
    {
        return ['title_ar' => 'عرض', 'body_ar' => 'خصم اليوم', 'title_en' => 'Offer', 'body_en' => 'Save today'];
    }

    public function test_duplicate_offers_and_daily_cap_are_enforced_at_delivery_across_audiences(): void
    {
        $this->freezeTime();
        Mail::fake();
        [$place] = $this->catalog();
        $user = User::factory()->create(['notification_locale' => 'en']);
        $user->favorites()->create(['place_id' => $place->id]);
        $second = [...$this->offer(), 'title_en' => 'Summer special', 'title_ar' => 'عرض الصيف'];
        SendCampaign::dispatchSync($place->id, $this->offer());
        DeliverCampaign::dispatchSync($user->id, null, $this->offer());
        $this->travel(23)->hours();
        DeliverCampaign::dispatchSync($user->id, null, $second);
        app(NotificationDelivery::class)->event($user->refresh(), 'confirmed', ['venue' => 'Court']);
        Mail::assertSent(AppNotice::class, 2);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->heading === 'Booking confirmed');
        $this->travel(1)->hour();
        DeliverCampaign::dispatchSync($user->id, null, [...$this->offer(), 'body_en' => ' Save   today ']);
        DeliverCampaign::dispatchSync($user->id, null, $second);
        Mail::assertSent(AppNotice::class, 3);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->heading === 'Summer special');
        $this->assertDatabaseCount('promotion_deliveries', 2);
    }

    public function test_promotions_use_a_separate_queue_and_continue_in_bounded_batches(): void
    {
        $this->freezeTime();
        Queue::fake([SendCampaign::class, DeliverCampaign::class]);
        $users = User::factory()->count(61)->create();
        SendCampaign::dispatch(null, $this->offer());
        Queue::assertPushedOn('promotions', SendCampaign::class);
        Queue::pushed(SendCampaign::class)->first()->handle();
        Queue::assertPushed(DeliverCampaign::class, 60);
        Queue::assertPushedOn('promotions', DeliverCampaign::class);
        $next = Queue::pushed(SendCampaign::class)->last();
        $this->assertTrue($next->delay->equalTo(now()->addMinute()));
        User::factory()->create();
        $next->handle();
        $this->assertSame($users->modelKeys(), Queue::pushed(DeliverCampaign::class)->pluck('userId')->all());
    }

    public function test_concurrent_campaigns_share_a_rate_limit_and_release_excess_work_without_claiming_it(): void
    {
        Mail::fake();
        $this->freezeTime();
        $users = User::factory()->count(61)->create(['app_notifications' => false]);
        foreach ($users->take(60) as $user) {
            DeliverCampaign::dispatchSync($user->id, null, $this->offer());
        }
        $last = $users->last();
        $job = (new DeliverCampaign($last->id, null, [...$this->offer(), 'title_en' => 'Another offer']))->withFakeQueueInteractions();
        $job->handle(app(NotificationDelivery::class));
        $job->assertReleased();
        $this->assertDatabaseMissing('promotion_deliveries', ['user_id' => $last->id]);
        Mail::assertSent(AppNotice::class, 60);
        $this->travel(61)->seconds();
        $job->handle(app(NotificationDelivery::class));
        Mail::assertSent(AppNotice::class, 61);
        Mail::assertSent(AppNotice::class, fn ($mail) => $mail->hasTo($last->email));
    }

    public function test_notification_email_is_queued_separately_and_rechecks_consent_before_delivery(): void
    {
        Mail::fake();
        Queue::fake([SendNoticeEmail::class]);
        $user = User::factory()->create()->refresh();
        $push = $this->mock(FirebasePush::class);
        $push->shouldReceive('send')->twice()->andReturn(1);
        $delivery = app(NotificationDelivery::class);
        $delivery->event($user, 'confirmed', ['venue' => 'Court']);
        $delivery->send($user, 'Offer', 'Save today', 'en', promotion: true);
        Queue::assertPushedOn('emails', SendNoticeEmail::class);
        Queue::assertPushedOn('promotion-emails', SendNoticeEmail::class);
        Mail::assertNothingSent();
        $jobs = Queue::pushed(SendNoticeEmail::class);
        $jobs->first()->handle();
        (clone $jobs->first())->handle();
        $user->forceFill(['email_notifications' => false])->save();
        $jobs->last()->handle();
        Mail::assertSent(AppNotice::class, 1);
    }

    public function test_equal_membership_expirations_cross_the_batch_boundary_without_duplicates(): void
    {
        $this->freezeTime();
        Queue::fake([SendReminder::class, SendBookingPush::class, SendVenueNotice::class]);
        [,, $package] = $this->catalog();
        $admin = User::factory()->create(['is_admin' => true]);
        $service = app(BookingService::class);
        $ids = [];
        foreach (User::factory()->count(101)->create() as $user) {
            $booking = $service->purchasePackage($user, $package->id, 'same-expiry');
            $service->confirm($booking, $admin);
            $ids[] = $booking->id;
        }
        $this->travel(29)->days();
        SendReminder::due();
        $this->assertSame($ids, Queue::pushed(SendReminder::class)->pluck('bookingId')->all());
    }
}
