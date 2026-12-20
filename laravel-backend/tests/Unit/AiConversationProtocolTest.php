<?php

namespace Tests\Unit;

use App\Services\AiConversationProtocol;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class AiConversationProtocolTest extends TestCase
{
    private function actionData(array $overrides = []): array
    {
        return array_replace([
            'action' => 'search_places', 'question_field' => '', 'intent' => 'discover',
            'location_mode' => 'keep', 'selected_place_ids' => [], 'reply' => 'Searching?',
        ], $overrides);
    }

    public function test_actions_are_explicit_and_independent_of_punctuation(): void
    {
        $output = AiConversationProtocol::normalizeAction($this->actionData());
        $this->assertSame('search_places', $output['action']);
        $output = AiConversationProtocol::normalizeAction($this->actionData([
            'action' => 'ask_question', 'question_field' => 'category', 'reply' => 'Choose an activity',
        ]));
        $this->assertSame('ask_question', $output['action']);
    }

    public function test_free_form_clarification_does_not_trigger_a_search_or_selection(): void
    {
        $output = AiConversationProtocol::normalizeAction($this->actionData([
            'action' => 'ask_question', 'reply' => 'Which two gyms?', 'selected_place_ids' => ['a'],
        ]));
        $this->assertSame('show_results', $output['action']);
        $this->assertSame('Which two gyms?', $output['reply']);
        $this->assertSame([], $output['selected_place_ids']);
        $this->assertSame('', $output['question_field']);
    }

    public function test_history_and_place_snapshots_are_bounded_and_unknown_ids_are_rejected(): void
    {
        $history = array_fill(0, 13, ['role' => 'user', 'content' => 'hello']);
        $this->assertTrue(Validator::make(['history' => $history], AiConversationProtocol::contextRules())->fails());
        $this->assertTrue(Validator::make($this->actionData([
            'action' => 'compare_places', 'selected_place_ids' => ['a', 'invented'],
        ]), AiConversationProtocol::outputRules(['a', 'b']))->fails());
        $this->assertTrue(Validator::make($this->actionData([
            'action' => 'compare_places', 'selected_place_ids' => ['b', 'a'],
        ]), AiConversationProtocol::outputRules(['a', 'b']))->passes());
    }

    public function test_comparison_requires_two_distinct_displayed_selections(): void
    {
        $this->expectException(ValidationException::class);
        AiConversationProtocol::normalizeAction($this->actionData([
            'action' => 'compare_places', 'selected_place_ids' => ['a'],
        ]));
    }

    public function test_discovery_never_waits_for_booking_date_or_time(): void
    {
        $output = AiConversationProtocol::normalizeAction($this->actionData([
            'action' => 'ask_question', 'question_field' => 'date_time', 'intent' => 'book',
        ]));
        $this->assertSame('search_places', $output['action']);
        $this->assertSame('', $output['question_field']);
        $this->assertStringNotContainsString('?', $output['reply']);
    }

    public function test_named_location_confirmation_cannot_be_empty(): void
    {
        $this->expectException(ValidationException::class);
        AiConversationProtocol::normalizeAction($this->actionData(['action' => 'confirm_location', 'location' => null]));
    }

    public function test_pending_question_and_confirmed_place_identity_are_validated(): void
    {
        $context = [
            'pending_question' => ['field' => 'max_price', 'text' => 'What is your monthly budget?'],
            'confirmed_location' => ['id' => 'google-place-id', 'label' => 'Al Yasmin', 'source' => 'google', 'latitude' => 24.8, 'longitude' => 46.6, 'aliases' => ['حي الياسمين']],
        ];
        $this->assertTrue(Validator::make($context, AiConversationProtocol::contextRules())->passes());
        $context['confirmed_location']['latitude'] = 200;
        $this->assertTrue(Validator::make($context, AiConversationProtocol::contextRules())->fails());
    }
}
