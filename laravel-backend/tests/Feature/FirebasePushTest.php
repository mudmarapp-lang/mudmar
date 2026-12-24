<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\FirebasePush;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FirebasePushTest extends TestCase
{
    use RefreshDatabase;

    public function test_only_current_customer_devices_receive_push_and_stale_tokens_are_pruned(): void
    {
        $this->freezeTime();
        Http::preventStrayRequests();
        Http::fake([
            'oauth2.googleapis.com/*' => Http::response(['access_token' => 'fake', 'expires_in' => 3600]),
            'fcm.googleapis.com/*' => Http::sequence()->push(['name' => 'ok'])->push(['error' => ['details' => [['errorCode' => 'UNREGISTERED']]]], 404)->push(['name' => 'booking'])->push(['name' => 'validated']),
        ]);
        $credentials = $this->configureCredentials();
        $user = User::factory()->create()->refresh();
        foreach (['active', 'stale', 'expired', 'other'] as $token) {
            $owner = $token === 'other' ? User::factory()->create() : $user;
            $session = $owner->createToken('customer', ['customer'], $token === 'expired' ? now()->subDay() : null);
            DB::table('fcm_tokens')->insert(['personal_access_token_id' => $session->accessToken->id, 'token' => $token, 'updated_at' => now()]);
        }
        $user->app_notifications = false;
        $this->assertSame(0, app(FirebasePush::class)->send($user, 'test', 'message'));
        Http::assertNothingSent();
        $this->artisan('mudmar:push', ['user' => $user->id, 'title' => 'Title', 'body' => 'Body'])->expectsOutput('FCM accepted 1 device messages.')->assertSuccessful();
        $this->assertDatabaseMissing('fcm_tokens', ['token' => 'stale']);
        $this->assertDatabaseCount('fcm_tokens', 3);
        $this->assertSame(1, app(FirebasePush::class)->send($user->refresh(), 'Booking', 'Confirmed', 42));
        Http::assertSent(fn (Request $request) => ($request['message']['data'] ?? null) === ['booking_id' => '42']);
        $this->artisan('mudmar:push-check')->assertSuccessful();
        Http::assertSent(fn (Request $request) => ($request['validate_only'] ?? false) === true);
        Http::assertSentCount(5);
    }

    public function test_firebase_refreshes_early_and_retries_an_unauthorized_request_once(): void
    {
        $this->freezeTime();
        $credentials = $this->configureCredentials();
        Http::preventStrayRequests();
        Http::fake([
            'oauth2.googleapis.com/*' => Http::sequence()->push(['access_token' => 'initial', 'expires_in' => 3600])->push(['access_token' => 'renewed', 'expires_in' => 3600])->push(['access_token' => 'recovered']),
            'fcm.googleapis.com/*' => Http::sequence()->push([])->push([])->push([], 401)->push([]),
        ]);
        $this->assertTrue(app(FirebasePush::class)->validateConnection());
        $this->travel(55)->minutes();
        $this->assertTrue(app(FirebasePush::class)->validateConnection());
        Http::assertSent(fn (Request $request) => $request->hasHeader('Authorization', 'Bearer renewed'));
        $this->assertTrue(app(FirebasePush::class)->validateConnection());
        Http::assertSent(fn (Request $request) => $request->hasHeader('Authorization', 'Bearer recovered'));
        Http::assertSentCount(7);
    }

    /** @return resource */
    private function configureCredentials()
    {
        $file = tmpfile();
        openssl_pkey_export(openssl_pkey_new(['private_key_bits' => 2048]), $key);
        fwrite($file, json_encode(['project_id' => 'mudmar-67a80', 'client_email' => 'test@example.org', 'private_key' => $key]));
        config(['services.fcm.credentials' => stream_get_meta_data($file)['uri']]);

        return $file;
    }
}
