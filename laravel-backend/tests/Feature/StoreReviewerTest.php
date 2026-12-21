<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\SmsOtpSender;
use App\Services\StoreReviewer;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class StoreReviewerTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Mail::fake();
        $this->mock(SmsOtpSender::class)->shouldNotReceive('send');
        StoreReviewer::provision('Google', '0510000001', Hash::make('123456'));
        StoreReviewer::provision('Apple', '0510000002', Hash::make('654321'));
    }

    private function login(string $phone = '510000001'): array
    {
        return $this->postJson('/api/v1/login', compact('phone'))->assertOk()
            ->assertJsonMissingPath('token')->assertJsonMissingPath('hash')->json();
    }

    public function test_reusable_codes_are_scoped_to_their_customer_and_never_sent(): void
    {
        $pending = $this->login();
        $this->travel(31)->seconds();
        $pending = $this->postJson('/api/v1/resend-verification', $pending)->assertOk()->json();
        $this->postJson('/api/v1/verify-phone', $pending + ['code' => '654321'])->assertUnprocessable();
        $token = $this->postJson('/api/v1/verify-phone', $pending + ['code' => '123456'])
            ->assertOk()->assertJsonPath('user.is_admin', false)->assertJsonMissingPath('user.code_hash')->json('token');
        $this->withToken($token)->getJson('/api/v1/profile')->assertOk()->assertJsonPath('user.name', 'Google Reviewer');
        $this->getJson('/api/v1/payment-options')->assertExactJson(['online' => false]);
        $this->postJson('/api/v1/bookings', ['type' => 'package', 'package_id' => 100])->assertForbidden();
        $this->travel(61)->seconds();
        $this->postJson('/api/v1/profile/email')->assertForbidden();
        $this->putJson('/api/v1/profile/password')->assertForbidden();
        $this->postJson('/api/v1/logout')->assertNoContent();
        $this->travel(2)->hours();
        foreach (['0510000001' => '123456', '0510000002' => '654321'] as $phone => $code) {
            $this->postJson('/api/v1/verify-phone', $this->login($phone) + compact('code'))->assertOk();
        }
        Mail::assertNothingSent();
    }

    public function test_rotation_and_privilege_changes_invalidate_pending_logins(): void
    {
        $pending = $this->login();
        DB::table('store_reviewers')->where('store', 'Google')->update(['code_hash' => Hash::make('246810')]);
        $this->postJson('/api/v1/verify-phone', $pending + ['code' => '123456'])->assertUnprocessable();
        User::where('phone', '0510000002')->update(['is_admin' => true]);
        $this->postJson('/api/v1/login', ['phone' => '0510000002'])->assertForbidden();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }
}
