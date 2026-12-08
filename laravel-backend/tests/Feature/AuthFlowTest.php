<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class AuthFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_accepts_eight_characters_and_rejects_seven(): void
    {
        Mail::fake();
        $body = ['name' => 'Customer', 'email' => 'eight@example.test', 'password' => 'Abcd123', 'password_confirmation' => 'Abcd123'];
        $this->postJson('/api/v1/register', $body)->assertUnprocessable()->assertJsonValidationErrors('password');
        $body['password'] = $body['password_confirmation'] = 'Abcde123';
        $this->postJson('/api/v1/register', $body)->assertCreated();
    }

    private function register(): array
    {
        return $this->postJson('/api/v1/register', [
            'name' => 'Test Customer', 'email' => 'customer@example.com',
            'password' => 'StrongPassword123', 'password_confirmation' => 'StrongPassword123',
            'is_admin' => true, 'email_verified_at' => now(),
        ])->assertCreated()->assertJsonMissingPath('token')->json();
    }

    public function test_local_registration_requires_the_fixed_code_before_issuing_a_token(): void
    {
        $this->app->instance('env', 'local');
        Mail::fake();
        $pending = $this->register();
        $user = User::where('email', 'customer@example.com')->firstOrFail();
        $this->assertNull($user->email_verified_at);
        $this->assertFalse($user->is_admin);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->postJson('/api/v1/verify-email', ['challenge' => $pending['challenge'], 'code' => '000000'])->assertUnprocessable();
        $token = $this->postJson('/api/v1/verify-email', ['challenge' => $pending['challenge'], 'code' => '111111'])->assertOk()->json('token');
        $this->assertNotNull($user->fresh()->email_verified_at);
        $this->withToken($token)->getJson('/api/v1/me')->assertOk()->assertJsonPath('email', $user->email);
        $this->postJson('/api/v1/verify-email', ['challenge' => $pending['challenge'], 'code' => '111111'])->assertUnprocessable();
        Mail::assertNothingSent();
    }

    public function test_expired_codes_are_rejected_and_resending_invalidates_the_old_challenge(): void
    {
        $this->app->instance('env', 'local');
        $this->freezeTime();
        $pending = $this->register();
        $this->postJson('/api/v1/resend-verification', ['challenge' => $pending['challenge']])->assertTooManyRequests();
        $this->travel(31)->seconds();
        $new = $this->postJson('/api/v1/resend-verification', ['challenge' => $pending['challenge'], 'email' => 'updated@example.com'])->assertOk()->assertJsonPath('email', 'updated@example.com')->json();
        $this->postJson('/api/v1/verify-email', ['challenge' => $pending['challenge'], 'code' => '111111'])->assertUnprocessable();
        $this->travel(11)->minutes();
        $this->postJson('/api/v1/verify-email', ['challenge' => $new['challenge'], 'code' => '111111'])->assertUnprocessable();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_unverified_login_returns_a_challenge_and_inactive_login_is_rejected(): void
    {
        $this->app->instance('env', 'local');
        $user = User::factory()->unverified()->create(['password' => 'StrongPassword123']);
        $this->postJson('/api/v1/login', ['email' => $user->email, 'password' => 'wrong'])->assertUnprocessable();
        $this->postJson('/api/v1/login', ['email' => $user->email, 'password' => 'StrongPassword123'])->assertOk()->assertJsonPath('verification_required', true)->assertJsonMissingPath('token');
        $user->forceFill(['is_active' => false])->save();
        $this->postJson('/api/v1/login', ['email' => $user->email, 'password' => 'StrongPassword123'])->assertUnprocessable();
    }

    public function test_verified_login_and_logout_revoke_the_issued_token(): void
    {
        $user = User::factory()->create(['password' => 'StrongPassword123']);
        $token = $this->postJson('/api/v1/login', ['email' => $user->email, 'password' => 'StrongPassword123'])->assertOk()->json('token');
        $this->withToken($token)->postJson('/api/v1/logout')->assertNoContent();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_attempt_limit_and_inactive_accounts_prevent_verification(): void
    {
        $this->app->instance('env', 'local');
        $this->freezeTime();
        $pending = $this->register();
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->travel(61)->seconds();
            $this->postJson('/api/v1/verify-email', ['challenge' => $pending['challenge'], 'code' => '000000'])->assertUnprocessable();
        }
        $this->travel(61)->seconds();
        $this->postJson('/api/v1/verify-email', ['challenge' => $pending['challenge'], 'code' => '111111'])->assertUnprocessable();
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $user = User::where('email', 'customer@example.com')->firstOrFail();
        $challenge = $this->postJson('/api/v1/login', ['email' => $user->email, 'password' => 'StrongPassword123'])->assertOk()->json('challenge');
        $user->forceFill(['is_active' => false])->save();
        $this->postJson('/api/v1/verify-email', ['challenge' => $challenge, 'code' => '111111'])->assertUnprocessable();
    }

    public function test_non_local_code_is_sent_by_email(): void
    {
        $pending = $this->register();
        $messages = app('mailer')->getSymfonyTransport()->messages();
        $this->assertCount(1, $messages);
        $body = $messages[0]->getOriginalMessage()->getTextBody();
        preg_match('/\b[0-9]{6}\b/', $body, $matches);
        $this->assertNotEmpty($matches);
        $this->postJson('/api/v1/verify-email', ['challenge' => $pending['challenge'], 'code' => $matches[0]])->assertOk()->assertJsonStructure(['token', 'user']);
    }
}
