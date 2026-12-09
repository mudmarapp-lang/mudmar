<?php

namespace Tests\Unit;

use App\Ai\Agents\DiscoveryAssistant;
use App\Http\Controllers\Api\AiAssistantController;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class AiAssistantControllerTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        config([
            'database.default' => 'sqlite', 'database.connections.sqlite.database' => ':memory:',
            'ai.providers.openrouter.key' => 'test-key', 'ai.assistant_model' => 'test/model',
        ]);
        DB::purge('sqlite');
        foreach (['categories', 'amenities'] as $table) {
            Schema::create($table, function (Blueprint $blueprint): void {
                $blueprint->id();
                $blueprint->string('name');
                $blueprint->string('name_en')->nullable();
                $blueprint->string('slug');
                $blueprint->boolean('is_active')->default(true);
            });
        }
    }

    private function actionData(array $overrides = []): array
    {
        return array_replace([
            'reply' => 'Searching nearby options', 'action' => 'search_places', 'question_field' => '',
            'intent' => 'discover', 'location_mode' => 'keep', 'selected_place_ids' => [],
            'search' => '', 'location' => '', 'category' => '', 'amenities' => [],
            'max_price' => 300, 'duration_days' => 30, 'section' => '', 'sort' => 'rating',
            'radius_km' => 15, 'use_location' => true, 'booking_type' => 'packages', 'date' => '', 'time' => '',
        ], $overrides);
    }

    private function invoke(array $input): array
    {
        return (new AiAssistantController)(Request::create('/api/v1/ai/assistant', 'POST', $input))->getData(true);
    }

    public function test_context_and_short_answer_reach_agent_and_explicit_action_is_returned(): void
    {
        DiscoveryAssistant::fake([$this->actionData()])->preventStrayPrompts();
        $response = $this->invoke([
            'message' => '300',
            'history' => [['role' => 'assistant', 'content' => 'What is your monthly budget?']],
            'pending_question' => ['field' => 'max_price', 'text' => 'What is your monthly budget?'],
            'confirmed_location' => ['id' => 'google-id', 'label' => 'Riyadh', 'latitude' => 24.7, 'longitude' => 46.6, 'source' => 'google', 'aliases' => ['الرياض']],
        ]);
        $this->assertSame('search_places', $response['action']);
        $this->assertTrue($response['search_ready']);
        $this->assertArrayNotHasKey('action', $response['preferences']);
        $this->assertSame(300, $response['preferences']['max_price']);
        DiscoveryAssistant::assertPrompted(fn ($prompt) => str_contains($prompt->prompt, '"pending_question":{"field":"max_price"') && str_contains($prompt->prompt, '"id":"google-id"'));
    }

    public function test_question_without_punctuation_waits_for_answer(): void
    {
        DiscoveryAssistant::fake([$this->actionData(['action' => 'ask_question', 'question_field' => 'category', 'reply' => 'Choose an activity'])])->preventStrayPrompts();
        $response = $this->invoke(['message' => 'Help me choose']);
        $this->assertFalse($response['search_ready']);
        $this->assertSame('category', $response['question_field']);
    }

    public function test_displayed_ordinals_allow_only_supplied_ids(): void
    {
        $places = array_map(fn (string $id, int $position): array => [
            'id' => $id, 'position' => $position, 'name' => "Venue $id", 'price' => 300,
            'price_period' => '30', 'rating' => 4.5, 'distance_km' => 2, 'amenities' => [], 'booking_type' => 'packages',
        ], ['a', 'b'], [1, 2]);
        DiscoveryAssistant::fake([$this->actionData(['action' => 'compare_places', 'selected_place_ids' => ['b', 'a']])])->preventStrayPrompts();
        $response = $this->invoke(['message' => 'Compare second and first', 'displayed_places' => $places]);
        $this->assertSame(['b', 'a'], $response['selected_place_ids']);
        $this->assertFalse($response['search_ready']);
        DiscoveryAssistant::fake([$this->actionData(['action' => 'select_place', 'selected_place_ids' => ['invented']])])->preventStrayPrompts();
        $response = $this->invoke(['message' => 'Open second', 'displayed_places' => $places]);
        $this->assertArrayHasKey('message', $response);
        $this->assertArrayNotHasKey('selected_place_ids', $response);
    }

    public function test_date_question_becomes_discovery_and_slot_budget_is_not_a_package_filter(): void
    {
        DiscoveryAssistant::fake([$this->actionData(['action' => 'ask_question', 'question_field' => 'date_time', 'intent' => 'book', 'booking_type' => 'slots'])])->preventStrayPrompts();
        $response = $this->invoke(['message' => 'Find me a court']);
        $this->assertSame('search_places', $response['action']);
        $this->assertNull($response['preferences']['max_price']);
        $this->assertNull($response['preferences']['duration_days']);
        $this->assertSame('', $response['question_field']);
    }

    public function test_actual_no_match_context_is_available_without_another_catalog_query(): void
    {
        DiscoveryAssistant::fake([$this->actionData(['action' => 'show_results', 'reply' => 'No results for the combined filters. Try changing one requirement.'])])->preventStrayPrompts();
        $response = $this->invoke(['message' => 'Why none?', 'last_result' => ['total' => 0, 'filters' => ['radius_km' => 15, 'max_price' => 300]]]);
        $this->assertSame('show_results', $response['action']);
        $this->assertFalse($response['search_ready']);
        DiscoveryAssistant::assertPrompted(fn ($prompt) => str_contains($prompt->prompt, '"last_result":{"total":0'));
    }
}
