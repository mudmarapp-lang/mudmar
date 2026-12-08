<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class ProfileFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_profile_requires_auth_and_only_updates_customer_fields(): void
    {
        $this->getJson('/api/v1/profile')->assertUnauthorized();
        $user = User::factory()->create();
        $other = User::factory()->create(['phone' => '+966512345678']);
        $this->actingAs($user, 'sanctum')->getJson('/api/v1/profile')->assertOk()->assertJsonPath('favorites_count', 0)->assertJsonPath('bookings_count', 0);
        $this->patchJson('/api/v1/profile', ['name' => 'أحمد العتيبي', 'phone' => '+966512345678'])->assertUnprocessable();
        $this->patchJson('/api/v1/profile', ['name' => '', 'phone' => '123'])->assertUnprocessable();
        $this->patchJson('/api/v1/profile', ['name' => 'أحمد العتيبي', 'phone' => '+966511111111', 'is_admin' => true, 'email' => 'changed@example.com'])->assertOk()->assertJsonPath('name', 'أحمد العتيبي');
        $this->assertFalse($user->fresh()->is_admin);
        $this->assertSame($user->email, $user->fresh()->email);
        $this->assertSame('+966512345678', $other->fresh()->phone);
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
        $body = ['current_password' => 'wrong', 'password' => 'NewPassword123', 'password_confirmation' => 'NewPassword123'];
        $this->withToken($token)->putJson('/api/v1/profile/password', $body)->assertUnprocessable();
        $body['current_password'] = 'OldPassword123';
        $body['password_confirmation'] = 'mismatch';
        $this->putJson('/api/v1/profile/password', $body)->assertUnprocessable();
        $body['password_confirmation'] = 'NewPassword123';
        $this->putJson('/api/v1/profile/password', $body)->assertNoContent();
        $this->assertTrue(Hash::check('NewPassword123', $user->fresh()->password));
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
