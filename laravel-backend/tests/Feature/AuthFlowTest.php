<?php

namespace Tests\Feature;

use App\Mail\LoginCode;
use App\Models\User;
use App\Services\SmsOtpSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Mail;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class AuthFlowTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Cache::flush();
        $this->app->instance('env', 'local');
        config(['sms.default' => 'local']);
    }

    public function test_fcm_registration_follows_the_authenticated_session(): void
    {
        $url = '/api/v1/me/fcm-token';
        $this->putJson($url)->assertUnauthorized();
        $user = User::factory()->create();
        $this->withToken($user->createToken('customer', ['customer'])->plainTextToken);
        $this->putJson($url, ['fcm_token' => ''])->assertUnprocessable();
        foreach (['initial', 'initial', 'rotated'] as $token) {
            $this->putJson($url, ['fcm_token' => $token])->assertNoContent();
            $this->assertDatabaseCount('fcm_tokens', 1);
            $this->assertDatabaseHas('fcm_tokens', ['token' => $token]);
        }
        $this->postJson('/api/v1/logout')->assertNoContent();
        $this->assertDatabaseCount('fcm_tokens', 0);
    }

    public function test_owner_push_token_is_scoped_to_owner_session_and_language(): void
    {
        $user = User::factory()->create(['notification_locale' => 'ar']);
        $session = $user->createToken('owner-app', ['owner']);
        $this->withToken($session->plainTextToken)->withHeader('Accept-Language', 'en');
        $this->putJson('/api/v1/owner/me/fcm-token', ['fcm_token' => 'owner-device'])->assertNoContent();
        $this->assertDatabaseHas('fcm_tokens', ['token' => 'owner-device', 'personal_access_token_id' => $session->accessToken->id]);
        $this->assertDatabaseHas('users', ['id' => $user->id, 'notification_locale' => 'ar', 'owner_notification_locale' => 'en']);
        $this->putJson('/api/v1/me/fcm-token', ['fcm_token' => 'owner-device'])->assertForbidden();
    }

    private function register(): array
    {
        return $this->postJson('/api/v1/register', [
            'name' => 'Test Customer', 'phone' => '512345678', 'is_admin' => true,
        ])->assertCreated()->assertJsonMissingPath('token')->assertJsonPath('phone', '0512345678')->json();
    }

    public function test_registration_creates_an_account_only_after_mobile_verification(): void
    {
        $pending = $this->register();
        $this->assertDatabaseCount('users', 0);
        $this->verify($pending, '000000')->assertUnprocessable();
        $token = $this->verify($pending)->assertOk()->json('token');
        $user = User::firstOrFail();
        $this->assertNull($user->email);
        $this->assertNull($user->password);
        $this->assertNotNull($user->phone_verified_at);
        $this->assertFalse($user->is_admin);
        $this->withToken($token)->getJson('/api/v1/me')->assertOk()->assertJsonPath('phone', '0512345678');
        $this->verify($pending)->assertUnprocessable();
    }

    private function verify(array $pending, string $code = '111111'): TestResponse
    {
        return $this->postJson('/api/v1/verify-phone', ['challenge' => $pending['challenge'], 'code' => $code]);
    }

    public function test_both_mobile_formats_require_otp_on_every_login(): void
    {
        User::factory()->create(['phone' => '0512345678']);
        foreach (['512345678', '0512345678'] as $phone) {
            $pending = $this->postJson('/api/v1/login', ['phone' => $phone])->assertOk()->assertJsonMissingPath('token')->json();
            $token = $this->verify($pending)->assertOk()->json('token');
            $this->app['auth']->forgetGuards();
            $this->withToken($token)->postJson('/api/v1/logout')->assertNoContent();
            $this->assertDatabaseCount('personal_access_tokens', 0);
            $this->app['auth']->forgetGuards();
            $this->travel(31)->seconds();
        }
    }

    public function test_login_and_resend_email_the_same_code_as_sms_to_the_verified_address(): void
    {
        Mail::fake();
        $this->freezeTime();
        $this->app->instance('env', 'testing');
        $user = User::factory()->create(['phone' => '0512345678']);
        $codes = [];
        $this->mock(SmsOtpSender::class)->shouldReceive('send')->twice()->withArgs(function (string $phone, string $code) use (&$codes): bool {
            $codes[] = $code;

            return $phone === '0512345678';
        });

        $pending = $this->postJson('/api/v1/login', ['phone' => $user->phone, 'email' => 'other@example.com'])
            ->assertOk()->assertJsonMissingPath('email')->json();
        Mail::assertSent(LoginCode::class, 1);
        $this->travel(31)->seconds();
        $new = $this->postJson('/api/v1/resend-verification', ['challenge' => $pending['challenge']])->assertOk()->json();

        $messages = Mail::sent(LoginCode::class);
        $this->assertSame($codes, $messages->pluck('code')->all());
        foreach ($messages as $message) {
            $message->assertTo($user->email);
            $message->assertSeeInHtml($message->code);
            $message->assertSeeInText($message->code);
        }
        $this->verify($new, $messages->last()->code)->assertOk();
    }

    public function test_login_without_a_verified_email_uses_only_sms(): void
    {
        Mail::fake();
        $user = User::factory()->unverified()->create(['phone' => '0512345678']);
        $pending = $this->postJson('/api/v1/login', ['phone' => $user->phone])->assertOk()->json();

        Mail::assertNothingSent();
        $this->verify($pending)->assertOk();
    }

    public function test_email_failure_does_not_prevent_sms_login(): void
    {
        $user = User::factory()->create(['phone' => '0512345678']);
        Mail::shouldReceive('to')->once()->with($user->email)->andThrow(new \RuntimeException('Mail unavailable'));

        $pending = $this->postJson('/api/v1/login', ['phone' => $user->phone])->assertOk()->json();
        $this->verify($pending)->assertOk();
    }

    public function test_invalid_numbers_missing_names_and_duplicate_registration_are_rejected(): void
    {
        foreach (['123', '0612345678', '+966512345678', '05123456789'] as $phone) {
            $this->postJson('/api/v1/register', ['name' => 'Customer', 'phone' => $phone])->assertUnprocessable()->assertJsonValidationErrors('phone');
            $this->travel(61)->seconds();
        }
        $this->postJson('/api/v1/register', ['phone' => '512345678'])->assertUnprocessable()->assertJsonValidationErrors('name');
        User::factory()->create(['phone' => '0512345678']);
        $this->postJson('/api/v1/register', ['name' => 'Customer', 'phone' => '512345678'])->assertUnprocessable();
    }

    public function test_resend_cooldown_rotation_and_expiry(): void
    {
        $this->freezeTime();
        $pending = $this->register();
        $this->postJson('/api/v1/resend-verification', ['challenge' => $pending['challenge']])->assertTooManyRequests();
        $this->postJson('/api/v1/register', ['name' => 'Another', 'phone' => '0512345678'])->assertTooManyRequests();
        $this->travel(31)->seconds();
        $new = $this->postJson('/api/v1/resend-verification', ['challenge' => $pending['challenge']])->assertOk()->json();
        $this->verify($pending)->assertUnprocessable();
        $this->travel(11)->minutes();
        $this->verify($new)->assertUnprocessable();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_attempt_limit_and_inactive_accounts_prevent_verification(): void
    {
        $this->freezeTime();
        $pending = $this->register();
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->travel(61)->seconds();
            $this->verify($pending, '000000')->assertUnprocessable();
        }
        $this->travel(61)->seconds();
        $this->verify($pending)->assertUnprocessable();
        $user = User::factory()->create(['phone' => '0512345678']);
        $pending = $this->postJson('/api/v1/login', ['phone' => '512345678'])->assertOk()->json();
        $user->forceFill(['is_active' => false])->save();
        $this->verify($pending)->assertUnprocessable();
        $this->travel(31)->seconds();
        $this->postJson('/api/v1/login', ['phone' => '512345678'])->assertUnprocessable();
    }

    public function test_local_gateway_is_rejected_in_production(): void
    {
        $this->app->instance('env', 'production');
        $this->postJson('/api/v1/register', ['name' => 'Customer', 'phone' => '512345678'])->assertStatus(503);
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_random_code_is_delivered_to_the_sms_sender_outside_local(): void
    {
        $this->app->instance('env', 'testing');
        config(['sms.default' => '4jawaly']);
        $delivered = null;
        $this->mock(SmsOtpSender::class)->shouldReceive('send')->once()->withArgs(function (string $phone, string $code) use (&$delivered): bool {
            $delivered = $code;

            return $phone === '0512345678' && preg_match('/^[0-9]{6}$/', $code) === 1;
        });
        $pending = $this->register();
        $this->verify($pending, $delivered)->assertOk();
    }
}
