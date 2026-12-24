<?php

namespace Tests\Feature;

use App\Jobs\PushAppleWalletPass;
use App\Jobs\SyncWalletPass;
use App\Models\Booking;
use App\Models\Category;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use App\Models\Resource;
use App\Models\User;
use App\Models\WalletPass;
use App\Services\AppleWalletService;
use App\Services\BookingAccessService;
use App\Services\BookingService;
use App\Services\GoogleWalletService;
use App\Services\WalletService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\RequestException;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Symfony\Component\Process\Process;
use Tests\TestCase;
use ZipArchive;

class WalletPassTest extends TestCase
{
    use RefreshDatabase;

    private string $credentials;

    protected function setUp(): void
    {
        parent::setUp();
        Queue::fake();
        Http::preventStrayRequests();
        $this->travelTo(now()->setDate(2026, 12, 15)->setTime(12, 0));
        $this->credentials = sys_get_temp_dir().'/mudmar-wallet-test-'.Str::uuid();
        File::ensureDirectoryExists($this->credentials, 0700);
    }

    protected function tearDown(): void
    {
        File::deleteDirectory($this->credentials);
        parent::tearDown();
    }

    private function booking(string $type = 'package'): Booking
    {
        $org = Organization::create(['name' => 'Club', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Sports', 'slug' => (string) Str::uuid()]);
        $place = Place::create(['organization_id' => $org->id, 'category_id' => $category->id, 'name' => 'نادي مضمار', 'slug' => (string) Str::uuid(), 'address' => 'حي الياسمين، الرياض', 'latitude' => 24.8, 'longitude' => 46.6, 'booking_type' => 'both', 'status' => 'published']);
        $user = User::factory()->create();
        if ($type === 'package') {
            $package = Package::create(['place_id' => $place->id, 'name' => 'الاشتراك الشهري', 'price_riyal' => 299, 'benefit_type' => 'period_access', 'validity_days' => 30]);
            $booking = app(BookingService::class)->purchasePackage($user, $package->id, (string) Str::uuid());
            app(BookingService::class)->confirm($booking, User::factory()->create(['is_admin' => true]));

            return $booking->fresh();
        }
        $resource = Resource::create(['place_id' => $place->id, 'name' => 'ملعب ٢']);
        $booking = Booking::create(['reference' => (string) Str::uuid(), 'user_id' => $user->id, 'place_id' => $place->id, 'type' => 'slot', 'status' => 'confirmed', 'subtotal_riyal' => 120, 'tax_riyal' => 0, 'total_riyal' => 120, 'currency' => 'SAR', 'idempotency_key' => (string) Str::uuid()]);
        $booking->slotBooking()->create(['place_id' => $place->id, 'resource_id' => $resource->id, 'starts_at' => now()->addDay(), 'ends_at' => now()->addDay()->addHour()]);

        return $booking;
    }

    private function configure(): void
    {
        $key = openssl_pkey_new(['private_key_bits' => 2048]);
        openssl_pkey_export($key, $private);
        $csr = openssl_csr_new(['commonName' => 'Wallet test'], $key);
        $certificate = openssl_csr_sign($csr, null, $key, 2);
        openssl_x509_export($certificate, $pem);
        file_put_contents($this->credentials.'/key.pem', $private);
        file_put_contents($this->credentials.'/cert.pem', $pem);
        file_put_contents($this->credentials.'/google.json', json_encode(['client_email' => 'wallet@example.test', 'private_key' => $private]));
        config(['wallet.apple.enabled' => true, 'wallet.apple.pass_type_id' => 'pass.com.mudmar.test', 'wallet.apple.team_id' => 'MUDMARTEST', 'wallet.apple.certificate' => $this->credentials.'/cert.pem', 'wallet.apple.private_key' => $this->credentials.'/key.pem', 'wallet.apple.wwdr_certificate' => $this->credentials.'/cert.pem', 'wallet.google.enabled' => true, 'wallet.google.issuer_id' => '123456', 'wallet.google.service_account' => $this->credentials.'/google.json', 'wallet.google.logo_url' => 'https://example.test/logo.png']);
    }

    public function test_active_filter_includes_unended_slots_and_memberships_before_pagination(): void
    {
        $membership = $this->booking();
        $slot = $this->booking('slot');
        $slot->update(['user_id' => $membership->user_id]);
        $this->booking('slot');
        $this->actingAs($membership->user, 'sanctum');
        $url = '/api/v1/bookings?status=active&per_page=1';
        $this->getJson($url)->assertOk()->assertJsonPath('total', 2)->assertJsonPath('data.0.id', $slot->id);
        $this->getJson($url.'&page=2')->assertJsonPath('data.0.id', $membership->id);
        $slot->update(['status' => 'pending']);
        $this->getJson($url)->assertJsonPath('total', 1);
        $slot->update(['status' => 'confirmed']);
        $this->travelTo($slot->slotBooking->starts_at);
        $this->getJson($url)->assertJsonPath('total', 2);
        $this->travelTo($slot->slotBooking->ends_at);
        $this->getJson($url)->assertJsonPath('total', 1)->assertJsonPath('data.0.id', $membership->id);
    }

    public function test_google_titles_distinguish_slots_and_memberships_without_replacing_details(): void
    {
        $this->configure();
        foreach (['slot' => 'حجز موعد', 'package' => 'اشتراك'] as $type => $label) {
            $pass = app(WalletService::class)->issue($this->booking($type), 'google');
            $object = app(GoogleWalletService::class)->object($pass);
            $this->assertSame('مضمار · '.$label, $object['cardTitle']['defaultValue']['value']);
            $this->assertSame($pass->snapshot['detail'], $object['subheader']['defaultValue']['value']);
        }
    }

    public function test_wallet_endpoints_enforce_ownership_eligibility_and_provider_flags(): void
    {
        $booking = $this->booking();
        $url = '/api/v1/bookings/'.$booking->id.'/wallet';
        $this->getJson($url)->assertUnauthorized();
        $this->actingAs(User::factory()->create(), 'sanctum')->postJson($url, ['provider' => 'apple'])->assertForbidden();
        $this->actingAs($booking->user, 'sanctum')->getJson($url)->assertOk()->assertJsonPath('eligible', true)->assertJsonPath('apple', false);
        $this->postJson($url, ['provider' => 'apple'])->assertStatus(503);
        $this->configure();
        $this->postJson($url, ['provider' => 'unknown'])->assertUnprocessable();
        $booking->update(['status' => 'pending']);
        $this->postJson($url, ['provider' => 'apple'])->assertUnprocessable();
        $this->assertDatabaseCount('wallet_passes', 0);
    }

    public function test_slot_qr_is_stable_and_live_validation_rejects_early_cancelled_and_expired_entry(): void
    {
        $booking = $this->booking('slot');
        $this->actingAs($booking->user, 'sanctum');
        $url = '/api/v1/bookings/'.$booking->id.'/access';
        $code = $this->getJson($url)->assertOk()->json('code');
        $this->getJson($url)->assertOk()->assertJsonPath('code', $code);
        $this->assertDatabaseCount('access_passes', 1);
        $pass = $booking->accessPasses()->first();
        $this->assertFalse(app(BookingAccessService::class)->valid($pass));
        $booking->payments()->create(['provider' => 'pay_on_arrival', 'status' => 'paid', 'amount_riyal' => $booking->total_riyal, 'currency' => 'SAR', 'idempotency_key' => (string) Str::uuid(), 'paid_at' => now()]);
        $this->travel(1)->days();
        $this->assertTrue(app(BookingAccessService::class)->valid($pass));
        $booking->slotBooking->update(['starts_at' => now()->addHours(2), 'ends_at' => now()->addHours(3)]);
        $this->assertFalse(app(BookingAccessService::class)->valid($pass));
        $booking->update(['status' => 'cancelled']);
        $this->assertFalse(app(BookingAccessService::class)->valid($pass));
        $this->getJson($url)->assertUnprocessable();
    }

    public function test_package_pass_reuses_existing_qr_and_revocation_removes_it_from_both_wallets(): void
    {
        $booking = $this->booking();
        $access = app(BookingAccessService::class)->issue($booking);
        $wallet = app(WalletService::class);
        $pass = $wallet->issue($booking, 'apple');
        $again = $wallet->issue($booking, 'google');
        $this->assertSame($pass->id, $again->id);
        $this->assertSame($pass->serial, $again->serial);
        $this->assertSame($access['code'], $pass->snapshot['code']);
        $this->assertSame('نادي مضمار', $pass->snapshot['place']);
        $this->assertSame('payment_required', $pass->snapshot['state']);
        $booking->packageBooking->customerPackage->accessPasses()->first()->update(['revoked_at' => now()]);
        $pass = $wallet->refresh($pass);
        $this->assertNull($pass->snapshot['code']);
        $this->assertTrue(app(AppleWalletService::class)->payload($pass)['voided']);
        $this->assertSame('INACTIVE', app(GoogleWalletService::class)->object($pass)['state']);
        $this->assertFalse(app(BookingAccessService::class)->valid($booking->packageBooking->customerPackage->accessPasses()->first()));
    }

    public function test_apple_archive_is_signed_and_callbacks_are_authenticated_with_incremental_updates(): void
    {
        $this->configure();
        $booking = $this->booking();
        $this->actingAs($booking->user, 'sanctum');
        $url = $this->postJson('/api/v1/bookings/'.$booking->id.'/wallet', ['provider' => 'apple'])->assertOk()->json('url');
        $bytes = $this->get($url)->assertOk()->assertHeader('Content-Type', 'application/vnd.apple.pkpass')->getContent();
        file_put_contents($this->credentials.'/pass.zip', $bytes);
        $zip = new ZipArchive;
        $this->assertTrue($zip->open($this->credentials.'/pass.zip'));
        $payload = json_decode($zip->getFromName('pass.json'), true);
        $this->assertSame('نادي مضمار', $payload['generic']['primaryFields'][0]['value']);
        $this->assertFalse($payload['voided']);
        foreach (json_decode($zip->getFromName('manifest.json'), true) as $name => $hash) {
            $this->assertSame($hash, sha1($zip->getFromName($name)));
        }
        file_put_contents($this->credentials.'/manifest.json', $zip->getFromName('manifest.json'));
        file_put_contents($this->credentials.'/signature', $zip->getFromName('signature'));
        $verify = new Process(['openssl', 'cms', '-verify', '-binary', '-inform', 'DER', '-in', $this->credentials.'/signature', '-content', $this->credentials.'/manifest.json', '-noverify', '-out', $this->credentials.'/verified']);
        $verify->run();
        $this->assertTrue($verify->isSuccessful(), $verify->getErrorOutput());
        $zip->close();
        $pass = WalletPass::first();
        $base = '/api/wallet/apple/v1';
        $registration = $base.'/devices/test-device/registrations/pass.com.mudmar.test/'.$pass->serial;
        $this->postJson($registration, ['pushToken' => str_repeat('a', 64)])->assertUnauthorized();
        $headers = ['Authorization' => 'ApplePass '.$pass->apple_auth_token];
        $this->postJson($registration, ['pushToken' => str_repeat('a', 64)], $headers)->assertCreated();
        $this->postJson($registration, ['pushToken' => str_repeat('b', 64)], $headers)->assertOk();
        $this->assertDatabaseCount('wallet_registrations', 1);
        $updates = $base.'/devices/test-device/registrations/pass.com.mudmar.test';
        $tag = $this->getJson($updates)->assertOk()->assertJsonPath('serialNumbers.0', $pass->serial)->json('lastUpdated');
        $this->getJson($updates.'?passesUpdatedSince='.$tag)->assertNoContent();
        $booking->update(['status' => 'cancelled']);
        app(WalletService::class)->refresh($pass);
        $this->getJson($updates.'?passesUpdatedSince='.$tag)->assertOk()->assertJsonPath('serialNumbers.0', $pass->serial);
        $this->get($base.'/passes/pass.com.mudmar.test/'.$pass->serial, $headers)->assertOk();
        $this->deleteJson($registration, [], $headers)->assertOk();
        $this->assertDatabaseCount('wallet_registrations', 0);
        $this->get(str_replace('signature=', 'signature=invalid', $url))->assertForbidden();
    }

    public function test_sync_uses_latest_state_is_idempotent_and_reconciles_expiry(): void
    {
        $this->configure();
        $booking = $this->booking('slot');
        $pass = app(WalletService::class)->issue($booking, 'google');
        Http::fake([
            'oauth2.googleapis.com/*' => Http::response(['access_token' => 'test-token']),
            'walletobjects.googleapis.com/*' => Http::response([], 200),
        ]);
        $job = new SyncWalletPass($pass->id);
        $booking->update(['status' => 'cancelled']);
        app()->call([$job, 'handle']);
        $this->assertSame('cancelled', $pass->fresh()->snapshot['state']);
        Http::assertSent(fn ($request) => $request->method() === 'PATCH' && $request['state'] === 'INACTIVE');
        $count = count(Http::recorded());
        app()->call([$job, 'handle']);
        $this->assertCount($count, Http::recorded());
        $booking->update(['status' => 'confirmed']);
        $this->travel(2)->days();
        app()->call([$job, 'handle']);
        $this->assertSame('expired', $pass->fresh()->snapshot['state']);
        Http::assertSent(fn ($request) => $request->method() === 'PATCH' && $request['state'] === 'EXPIRED');
    }

    public function test_google_demo_restricts_visibility_and_issuance_to_the_tester(): void
    {
        $this->configure();
        $booking = $this->booking();
        $this->actingAs($booking->user, 'sanctum');
        $url = '/api/v1/bookings/'.$booking->id.'/wallet';
        config(['wallet.google.test_user_id' => (string) User::factory()->create()->id]);
        $this->getJson($url)->assertOk()->assertJsonPath('google', false)->assertJsonPath('apple', true);
        $this->postJson($url, ['provider' => 'google'])->assertStatus(503);
        $this->assertDatabaseCount('wallet_passes', 0);

        config(['wallet.google.test_user_id' => (string) $booking->user_id]);
        $this->getJson($url)->assertOk()->assertJsonPath('google', true);
        Http::fake(['oauth2.googleapis.com/*' => Http::response(['access_token' => 'test-token']), 'walletobjects.googleapis.com/*' => Http::response([], 200)]);
        $this->postJson($url, ['provider' => 'google'])->assertOk();
    }

    public function test_google_issuance_returns_signed_save_link_and_updates_same_object(): void
    {
        $this->configure();
        Http::fake(['oauth2.googleapis.com/*' => Http::response(['access_token' => 'test-token']), 'walletobjects.googleapis.com/*' => Http::response([], 200)]);
        $booking = $this->booking();
        $this->actingAs($booking->user, 'sanctum');
        $url = '/api/v1/bookings/'.$booking->id.'/wallet';
        $save = $this->postJson($url, ['provider' => 'google'])->assertOk()->json('url');
        $this->assertStringStartsWith('https://pay.google.com/gp/v/save/', $save);
        $parts = explode('.', substr($save, strlen('https://pay.google.com/gp/v/save/')));
        $claims = json_decode(base64_decode(strtr($parts[1], '-_', '+/')), true);
        $id = $claims['payload']['genericObjects'][0]['id'];
        $this->postJson($url, ['provider' => 'google'])->assertOk();
        $this->assertDatabaseCount('wallet_passes', 1);
        Http::assertSent(fn ($request) => $request->method() === 'PATCH' && $request['id'] === $id && $request['barcode']['value'] === WalletPass::first()->snapshot['code']);
    }

    public function test_provider_outage_does_not_block_other_provider_and_retry_catches_up(): void
    {
        $this->configure();
        $booking = $this->booking();
        $wallet = app(WalletService::class);
        $pass = $wallet->issue($booking, 'apple');
        $pass = $wallet->issue($booking, 'google');
        $registration = DB::table('wallet_registrations')->insertGetId(['wallet_pass_id' => $pass->id, 'device_id' => 'test-device', 'push_token' => Crypt::encryptString(str_repeat('a', 64))]);
        Http::fake(['oauth2.googleapis.com/*' => Http::response(['access_token' => 'test-token']), 'walletobjects.googleapis.com/*' => Http::sequence()->push([], 503)->push([], 200)->push([], 200), 'api.push.apple.com/*' => Http::response([], 410)]);
        $job = new SyncWalletPass($pass->id);
        try {
            app()->call([$job, 'handle']);
            $this->fail('Expected retryable provider failure');
        } catch (RequestException) {
            $this->assertNull($pass->fresh()->google_synced_hash);
        }
        Queue::assertPushed(PushAppleWalletPass::class, fn ($job) => $job->registrationId === $registration);
        app()->call([$job, 'handle']);
        $this->assertSame($pass->fresh()->snapshot_hash, $pass->fresh()->google_synced_hash);
        app(AppleWalletService::class)->push($registration);
        $this->assertDatabaseMissing('wallet_registrations', ['id' => $registration]);
    }

    public function test_subscription_extension_preserves_qr_and_refreshes_access_validity(): void
    {
        $booking = $this->booking();
        $wallet = app(WalletService::class);
        $pass = $wallet->issue($booking, 'apple');
        $code = $pass->snapshot['code'];
        $version = $pass->change_id;
        $membership = $booking->packageBooking->customerPackage;
        $until = $membership->expires_at->copy()->addDays(15);
        $membership->update(['expires_at' => $until]);
        Queue::assertPushed(SyncWalletPass::class, fn ($job) => $job->passId === $pass->id);
        $pass = $wallet->refresh($pass);
        $this->assertSame($code, $pass->snapshot['code']);
        $this->assertGreaterThan($version, $pass->change_id);
        $this->assertTrue($membership->accessPasses()->first()->valid_until->equalTo($until));
        $this->assertStringEndsWith('+03:00', $pass->snapshot['until']);
    }

    public function test_checkin_creation_rejects_early_and_cancelled_credentials(): void
    {
        $booking = $this->booking('slot');
        app(BookingAccessService::class)->issue($booking);
        $pass = $booking->accessPasses()->first();
        try {
            $pass->checkIns()->create(['checked_in_at' => now()]);
            $this->fail('Early entry must be rejected');
        } catch (HttpException $exception) {
            $this->assertSame(422, $exception->getStatusCode());
        }
        $booking->payments()->create(['provider' => 'pay_on_arrival', 'status' => 'paid', 'amount_riyal' => $booking->total_riyal, 'currency' => 'SAR', 'idempotency_key' => (string) Str::uuid(), 'paid_at' => now()]);
        $this->travel(1)->days();
        $pass->checkIns()->create(['checked_in_at' => now()]);
        $booking->update(['status' => 'cancelled']);
        try {
            $pass->checkIns()->create(['checked_in_at' => now()]);
            $this->fail('Cancelled entry must be rejected');
        } catch (HttpException $exception) {
            $this->assertSame(422, $exception->getStatusCode());
        }
        $this->assertDatabaseCount('check_ins', 1);
    }

    public function test_wallet_reconciliation_retries_pending_changes_and_skips_synced_terminal_passes(): void
    {
        $this->configure();
        $booking = $this->booking('slot');
        $wallet = app(WalletService::class);
        $pass = $wallet->issue($booking, 'google');
        $this->assertTrue($pass->next_refresh_at->equalTo($booking->slotBooking->starts_at));
        $this->artisan('mudmar:sync-wallets')->assertSuccessful();
        Queue::assertPushedOn('wallets', SyncWalletPass::class, fn ($job) => $job->passId === $pass->id);
        $pass->update(['google_synced_hash' => $pass->snapshot_hash]);
        Queue::fake();
        $this->artisan('mudmar:sync-wallets')->assertSuccessful();
        Queue::assertNotPushed(SyncWalletPass::class);
        $this->artisan('mudmar:sync-wallets --recover')->assertSuccessful();
        Queue::assertPushed(SyncWalletPass::class, 1);
        $this->travelTo($booking->slotBooking->starts_at);
        Queue::fake();
        $this->artisan('mudmar:sync-wallets')->assertSuccessful();
        Queue::assertPushed(SyncWalletPass::class, 1);
        $pass = $wallet->refresh($pass);
        $this->assertTrue($pass->next_refresh_at->equalTo($booking->slotBooking->ends_at));
        $booking->update(['status' => 'cancelled']);
        $pass = $wallet->refresh($pass);
        $this->assertNull($pass->next_refresh_at);
        $pass->update(['google_synced_hash' => $pass->snapshot_hash]);
        Queue::fake();
        $this->artisan('mudmar:sync-wallets --recover')->assertSuccessful();
        Queue::assertNotPushed(SyncWalletPass::class);
    }
}
