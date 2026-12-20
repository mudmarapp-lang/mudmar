<?php

namespace App\Services;

use App\Ai\Agents\DiscoveryAssistant;
use GuzzleHttp\Psr7\Utils;
use Illuminate\JsonSchema\JsonSchemaTypeFactory;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\Http;
use Laravel\Ai\ObjectSchema;
use RuntimeException;
use Symfony\Component\HttpFoundation\StreamedResponse;
use Throwable;

/** The installed SDK's stream() cannot carry a structured output schema. */
class AssistantStream
{
    public function response(DiscoveryAssistant $agent, string $prompt, callable $validate): StreamedResponse
    {
        return response()->stream(function () use ($agent, $prompt, $validate): void {
            try {
                $schema = (new ObjectSchema($agent->schema(new JsonSchemaTypeFactory)))->toSchema();
                $response = Http::withToken(config('ai.providers.openrouter.key'))->withoutRedirecting()
                    ->withOptions(['stream' => true, 'read_timeout' => 35])->timeout(35)
                    ->post(config('ai.providers.openrouter.url').'/chat/completions', [
                        'model' => config('ai.assistant_model'), 'stream' => true, 'max_tokens' => 1600,
                        'messages' => [['role' => 'system', 'content' => $agent->instructions()], ['role' => 'user', 'content' => $prompt]],
                        'response_format' => ['type' => 'json_schema', 'json_schema' => ['name' => 'discovery', 'schema' => Arr::except($schema, ['name'])]],
                    ]);
                if (! $response->successful()) {
                    throw new RuntimeException('Assistant stream unavailable');
                }
                $stream = $response->toPsrResponse()->getBody();
                $buffer = '';
                $sent = '';
                while (! $stream->eof()) {
                    $line = trim(Utils::readLine($stream, 65536));
                    if (! str_starts_with($line, 'data:')) {
                        continue;
                    }
                    $payload = trim(substr($line, 5));
                    if ($payload === '[DONE]') {
                        break;
                    }
                    $event = json_decode($payload, true, flags: JSON_THROW_ON_ERROR);
                    if (isset($event['error'])) {
                        throw new RuntimeException('Interrupted assistant stream');
                    }
                    $buffer .= $event['choices'][0]['delta']['content'] ?? '';
                    if (strlen($buffer) > 32000) {
                        throw new RuntimeException('Oversized response');
                    }
                    // Preview just the leading reply string, including split escaped Unicode.
                    if (preg_match('/^\s*\{\s*"reply"\s*:\s*("(?:[^"\\\\]|\\\\.)*"?)/s', $buffer, $matches)) {
                        $fragment = $matches[1];
                        $preview = json_decode($fragment) ?? json_decode($fragment.'"');
                        if (is_string($preview) && $sent !== $preview && mb_strlen($preview) <= 2000) {
                            $sent = $preview;
                            $this->emit(['preview' => $sent]);
                        }
                    }
                }
                $this->emit(['result' => $validate(json_decode($buffer, true, flags: JSON_THROW_ON_ERROR))]);
            } catch (Throwable $error) {
                report($error);
                $this->emit(['error' => true]);
            }
        }, 200, ['Content-Type' => 'application/x-ndjson', 'Cache-Control' => 'no-store, no-transform', 'X-Accel-Buffering' => 'no']);
    }

    private function emit(array $event): void
    {
        echo json_encode($event, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR)."\n";
        if (! app()->runningUnitTests()) {
            if (ob_get_level() > 0) {
                ob_flush();
            }
            flush();
        }
    }
}
