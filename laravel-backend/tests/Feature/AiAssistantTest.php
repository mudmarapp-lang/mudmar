<?php

namespace Tests\Feature;

use App\Ai\Agents\DiscoveryAssistant;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\JsonSchema\JsonSchema;
use Illuminate\JsonSchema\JsonSchemaTypeFactory;
use Illuminate\Support\Facades\Validator;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AiAssistantTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config(['ai.providers.openrouter.key' => 'test-key', 'ai.assistant_model' => 'test/model']);
    }

    private function agentOutput(array $overrides = []): array
    {
        return array_replace([
            'reply' => 'أبحث لك عن الخيارات المناسبة.', 'action' => 'search_places', 'question_field' => '', 'intent' => 'discover', 'location_mode' => 'keep', 'selected_place_ids' => [],
            'search' => '', 'category' => '', 'amenities' => [], 'max_price' => 300,
            'duration_days' => 30, 'section' => '', 'sort' => 'rating', 'radius_km' => 5, 'use_location' => false,
            'booking_type' => 'packages', 'date' => '', 'time' => '',
        ], $overrides);
    }

    public function test_requires_an_active_authenticated_user(): void
    {
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertUnauthorized();
        Sanctum::actingAs(User::factory()->create(['is_active' => false]));
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertForbidden();
    }

    public function test_returns_validated_preferences_without_creating_a_booking(): void
    {
        Sanctum::actingAs(User::factory()->create());
        DiscoveryAssistant::fake([$this->agentOutput()])->preventStrayPrompts();
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي حتى ٣٠٠ ريال شهريًا'])
            ->assertOk()->assertJsonPath('preferences.max_price', 300)
            ->assertJsonPath('preferences.duration_days', 30)->assertJsonPath('preferences.search', null)
            ->assertJsonPath('search_ready', true)->assertJsonPath('preferences.use_location', true)->assertJsonPath('timezone', 'Asia/Riyadh');
        $this->assertDatabaseCount('bookings', 0);
    }

    public function test_preserves_valid_state_for_follow_up_and_rejects_invalid_input(): void
    {
        Sanctum::actingAs(User::factory()->create());
        DiscoveryAssistant::fake([$this->agentOutput(), $this->agentOutput(['sort' => 'price'])])->preventStrayPrompts();
        $state = $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertOk()->json('preferences');
        $this->postJson('/api/v1/ai/assistant', ['message' => 'أرخص', 'preferences' => $state])
            ->assertOk()->assertJsonPath('preferences.sort', 'price')->assertJsonPath('preferences.max_price', 300);
        DiscoveryAssistant::assertPrompted(fn ($prompt) => str_contains($prompt->prompt, '"previous_preferences":{') && str_contains($prompt->prompt, '"max_price":300'));
        $this->postJson('/api/v1/ai/assistant', ['message' => str_repeat('a', 2001)])->assertUnprocessable();
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي', 'preferences' => ['radius_km' => 999]])->assertUnprocessable();
    }

    public function test_slot_preferences_carry_date_and_time_without_using_package_prices(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $date = now('Asia/Riyadh')->addDay()->toDateString();
        DiscoveryAssistant::fake([$this->agentOutput(['booking_type' => 'slots', 'date' => $date, 'time' => '19:00'])])->preventStrayPrompts();
        $this->postJson('/api/v1/ai/assistant', ['message' => 'ملعب بكرة الساعة سبعة'])
            ->assertOk()->assertJsonPath('preferences.booking_type', 'slots')
            ->assertJsonPath('preferences.date', $date)->assertJsonPath('preferences.time', '19:00')
            ->assertJsonPath('preferences.max_price', null)->assertJsonPath('preferences.duration_days', null);
    }

    public function test_provider_failure_bad_output_and_missing_configuration_are_recoverable(): void
    {
        Sanctum::actingAs(User::factory()->create());
        DiscoveryAssistant::fake([$this->agentOutput(['amenities' => ['invented-amenity']])])->preventStrayPrompts();
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertStatus(503)->assertJsonStructure(['message']);
        DiscoveryAssistant::fake(fn () => throw new \RuntimeException('Provider unavailable'));
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertStatus(503);
        config(['ai.providers.openrouter.key' => null]);
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertStatus(503);
    }

    public function test_limits_ai_requests_before_contacting_the_provider(): void
    {
        Sanctum::actingAs(User::factory()->create());
        DiscoveryAssistant::fake(array_fill(0, 10, $this->agentOutput()))->preventStrayPrompts();
        for ($request = 0; $request < 10; $request++) {
            $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertOk();
        }
        $this->postJson('/api/v1/ai/assistant', ['message' => 'نادي'])->assertStatus(429);
        DiscoveryAssistant::assertPromptedTimes(10);
    }

    public function test_model_schema_rejects_radii_that_the_api_cannot_accept(): void
    {
        $schema = (new DiscoveryAssistant)->schema(new JsonSchemaTypeFactory);
        $rules = JsonSchema::rules(
            JsonSchema::object(['radius_km' => $schema['radius_km']]),
        );
        foreach ([0, 15.1, 16, 201] as $radius) {
            $this->assertTrue(Validator::make(['radius_km' => $radius], $rules)->fails());
        }
        $this->assertTrue(Validator::make(['radius_km' => 5], $rules)->passes());
        $this->assertTrue(Validator::make(['radius_km' => 15], $rules)->passes());
    }
}
