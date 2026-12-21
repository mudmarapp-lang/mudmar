<?php

namespace Tests\Feature;

use App\Mail\EmailChangeCode;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class ProfileFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_profile_requires_auth_and_only_updates_customer_fields(): void
    {
        $this->getJson('/api/v1/profile')->assertUnauthorized();
        $user = User::factory()->create(['phone' => '0511111111']);
        $other = User::factory()->create(['phone' => '+966512345678']);
        $this->actingAs($user, 'sanctum')->getJson('/api/v1/profile')->assertOk()->assertJsonPath('favorites_count', 0)->assertJsonPath('bookings_count', 0);
        $this->patchJson('/api/v1/profile', ['name' => 'أحمد العتيبي', 'phone' => '+966512345678'])->assertUnprocessable();
        $this->patchJson('/api/v1/profile', ['name' => '', 'phone' => '123'])->assertUnprocessable();
        $this->patchJson('/api/v1/profile', ['name' => 'أحمد العتيبي', 'is_admin' => true])->assertOk()->assertJsonPath('name', 'أحمد العتيبي');
        $this->patchJson('/api/v1/profile', ['name' => 'Customer', 'email' => 'changed@example.com'])->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->patchJson('/api/v1/profile', ['name' => 'Customer', 'phone' => null])->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->assertFalse($user->fresh()->is_admin);
        $this->assertSame($user->email, $user->fresh()->email);
        $this->assertSame('+966512345678', $other->fresh()->phone);
    }

    public function test_registered_mobile_is_immutable(): void
    {
        $user = User::factory()->create(['email' => null, 'password' => null, 'phone' => '0511111111']);
        User::factory()->create(['phone' => '+966512345678']);
        $this->actingAs($user, 'sanctum')->patchJson('/api/v1/profile', ['name' => 'Customer', 'phone' => '0511111111'])->assertOk();
        $this->patchJson('/api/v1/profile', ['name' => 'Customer', 'phone' => '0512345678'])->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->patchJson('/api/v1/profile', ['name' => 'Customer', 'phone' => '512345678'])->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->patchJson('/api/v1/profile', ['name' => 'Customer', 'phone' => '0599999999'])->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->assertSame('0511111111', $user->fresh()->phone);
    }

    public function test_email_changes_only_after_verification_and_code_is_bound_to_customer(): void
    {
        Mail::fake();
        $user = User::factory()->create();
        $other = User::factory()->create();
        $this->postJson('/api/v1/profile/email', ['email' => 'new@example.com'])->assertUnauthorized();
        $this->actingAs($user, 'sanctum')->postJson('/api/v1/profile/email', ['email' => 'NEW@example.com'])->assertOk()->assertJsonPath('email', 'new@example.com');
        $this->assertSame($user->email, $user->fresh()->email);
        Mail::assertSent(EmailChangeCode::class, function ($mail) use (&$code) {
            $code = $mail->code;

            return $mail->hasTo('new@example.com');
        });
        $this->postJson('/api/v1/profile/email', ['email' => 'new@example.com'])->assertTooManyRequests();
        $this->actingAs($other, 'sanctum')->postJson('/api/v1/profile/email/verify', ['code' => $code])->assertUnprocessable();
        $this->actingAs($user, 'sanctum')->postJson('/api/v1/profile/email/verify', ['code' => '000000'])->assertUnprocessable();
        $this->postJson('/api/v1/profile/email/verify', ['code' => $code])->assertOk()->assertJsonPath('email', 'new@example.com');
        $this->assertNotNull($user->fresh()->email_verified_at);
        $this->postJson('/api/v1/profile/email/verify', ['code' => $code])->assertUnprocessable();
    }

    public function test_email_verification_expires_limits_attempts_and_rechecks_uniqueness(): void
    {
        Mail::fake();
        $user = User::factory()->create(['email' => null]);
        $other = User::factory()->create();
        $this->actingAs($user, 'sanctum');
        $this->postJson('/api/v1/profile/email', ['email' => 'invalid'])->assertUnprocessable();
        $this->postJson('/api/v1/profile/email', ['email' => $other->email])->assertUnprocessable();
        $this->postJson('/api/v1/profile/email', ['email' => 'new@example.com'])->assertOk();
        Mail::assertSent(EmailChangeCode::class, function ($mail) use (&$code) {
            $code = $mail->code;

            return true;
        });
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->postJson('/api/v1/profile/email/verify', ['code' => '000000'])->assertUnprocessable();
        }
        $this->travel(61)->seconds();
        $this->postJson('/api/v1/profile/email/verify', ['code' => $code])->assertUnprocessable();
        $this->travel(31)->seconds();
        $this->postJson('/api/v1/profile/email', ['email' => 'new@example.com'])->assertOk();
        $latestCode = Mail::sent(EmailChangeCode::class)->last()->code;
        $other->update(['email' => 'new@example.com']);
        $this->postJson('/api/v1/profile/email/verify', ['code' => $latestCode])->assertUnprocessable();
        $other->update(['email' => 'other@example.com']);
        $this->travel(11)->minutes();
        $this->postJson('/api/v1/profile/email/verify', ['code' => $latestCode])->assertUnprocessable();
        $this->assertNull($user->fresh()->email);
    }

    public function test_notification_preferences_persist_only_for_current_customer(): void
    {
        $user = User::factory()->create();
        $other = User::factory()->create();
        $this->actingAs($user, 'sanctum')->putJson('/api/v1/profile/preferences', ['email_notifications' => false, 'app_notifications' => true])->assertOk()->assertJsonPath('email_notifications', false);
        $this->getJson('/api/v1/profile')->assertJsonPath('user.email_notifications', false);
        $this->assertTrue($other->fresh()->email_notifications);
        $this->putJson('/api/v1/profile/preferences', ['email_notifications' => 'invalid'])->assertUnprocessable();
    }

    public function test_password_change_checks_current_password_and_revokes_all_tokens(): void
    {
        $user = User::factory()->create(['password' => 'OldPassword123']);
        $token = $user->createToken('first')->plainTextToken;
        $user->createToken('second');
        $body = ['current_password' => 'wrong', 'password' => 'NewPass1', 'password_confirmation' => 'NewPass1'];
        $this->withToken($token)->putJson('/api/v1/profile/password', $body)->assertUnprocessable();
        $body['current_password'] = 'OldPassword123';
        $body['password_confirmation'] = 'mismatch';
        $this->putJson('/api/v1/profile/password', $body)->assertUnprocessable();
        $body['password'] = $body['password_confirmation'] = 'Abcd123';
        $this->putJson('/api/v1/profile/password', $body)->assertUnprocessable()->assertJsonValidationErrors('password');
        $body['password'] = $body['password_confirmation'] = 'NewPass1';
        $this->putJson('/api/v1/profile/password', $body)->assertNoContent();
        $this->assertTrue(Hash::check('NewPass1', $user->fresh()->password));
        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_booking_pagination_validates_bounds(): void
    {
        $this->actingAs(User::factory()->create(), 'sanctum');
        $this->getJson('/api/v1/bookings?per_page=51')->assertUnprocessable();
        $this->getJson('/api/v1/bookings?page=0')->assertUnprocessable();
        $this->getJson('/api/v1/bookings?per_page=1')->assertOk()->assertJsonPath('per_page', 1)->assertJsonPath('total', 0);
    }
}
