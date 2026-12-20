<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AssistantWorkspaceTest extends TestCase
{
    use RefreshDatabase;

    public function test_private_chats_and_optional_memory_are_editable_and_isolated(): void
    {
        $url = '/api/v1/ai/chats/'.Str::uuid();
        $this->getJson($url)->assertUnauthorized();
        Sanctum::actingAs($owner = User::factory()->create());
        $snapshot = ['history' => [['role' => 'user', 'content' => 'private chat']], 'preferences' => []];
        $this->putJson($url, $snapshot)->assertOk();
        $this->putJson('/api/v1/ai/memory', ['preferences' => 'private preference'])->assertOk();
        $this->assertStringNotContainsString('private chat', DB::table('assistant_chats')->value('snapshot'));
        $this->getJson('/api/v1/ai/chats?per_page=21')->assertUnprocessable();
        $this->getJson('/api/v1/ai/chats?per_page=1')->assertJsonPath('data.0.title', 'private chat')->assertJsonPath('total', 1);
        Sanctum::actingAs(User::factory()->create());
        $this->getJson($url)->assertNotFound();
        $this->deleteJson($url)->assertOk();
        $this->getJson('/api/v1/ai/memory')->assertJsonPath('preferences', null);
        Sanctum::actingAs($owner);
        $this->getJson($url)->assertExactJson($snapshot);
        $this->deleteJson($url)->assertOk();
        $this->getJson($url)->assertNotFound();
        $this->putJson('/api/v1/ai/memory', ['preferences' => null])->assertOk();
        $this->assertDatabaseCount('assistant_memory', 0);
    }
}
