<?php

namespace Tests\Feature;

use App\Filament\Resources\PackageResource\Pages\ManagePackage;
use App\Jobs\CheckAssistantAlert;
use App\Jobs\SendBookingPush;
use App\Models\Booking;
use App\Models\Category;
use App\Models\Organization;
use App\Models\OrganizationUser;
use App\Models\Package;
use App\Models\Place;
use App\Models\Resource;
use App\Models\User;
use App\Services\AvailabilityService;
use App\Services\BookingService;
use App\Services\FirebasePush;
use Carbon\CarbonImmutable;
use Database\Seeders\FigmaDemoSeeder;
use Filament\Facades\Filament;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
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
        $this->postJson("$path/check")->assertJsonPath('status', 'failed');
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

    public function test_assistant_filters_live_quotes_and_notifies_once_after_release(): void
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
        $watch = $this->postJson($url, $filters)->assertJsonPath('total', 0)->assertJsonPath('alternatives.slot_time.total', 1)->json('watch');
        Sanctum::actingAs(User::factory()->create()->refresh());
        $this->postJson('/api/v1/ai/alerts', ['watch' => $watch])->assertUnprocessable();
        Sanctum::actingAs($user);
        $this->postJson('/api/v1/ai/alerts', ['watch' => $watch])->assertOk();
        $id = $this->getJson('/api/v1/ai/alerts')->json('data.0.id');
        $push = $this->mock(FirebasePush::class);
        $push->shouldReceive('send')->once()->withArgs(fn ($recipient, $title, $body) => $recipient->is($user) && str_contains($body, '18:00'))->andReturn(1);
        CheckAssistantAlert::dispatchSync($id);
        $this->assertDatabaseCount('assistant_alerts', 1);
        app(BookingService::class)->cancel($booking, $user);
        CheckAssistantAlert::dispatchSync($id);
        $this->assertDatabaseCount('assistant_alerts', 0);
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
        CheckAssistantAlert::dispatchSync($id);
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
}
