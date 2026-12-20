<?php

namespace App\Http\Controllers\Api;

use App\Ai\Agents\DiscoveryAssistant;
use App\Http\Controllers\Controller;
use App\Models\Amenity;
use App\Models\Category;
use App\Services\AiConversationProtocol;
use App\Services\AssistantStream;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\StreamedResponse;
use Throwable;

class AiAssistantController extends Controller
{
    public function __invoke(Request $request): JsonResponse|StreamedResponse
    {
        $input = $request->validate([
            'message' => 'required|string|max:2000',
            'preferences' => 'sometimes|array',
        ] + AiConversationProtocol::contextRules());
        $amenities = Amenity::query()->orderBy('id')->limit(200)->get()->mapWithKeys(fn (Amenity $amenity) => [$amenity->slug => $amenity->localizedName()])->all();
        $categories = Category::query()->where('is_active', true)->orderBy('id')->limit(100)->get()->map(fn (Category $category) => $category->localizedName())->all();
        $rules = [
            'search' => 'present|nullable|string|max:100',
            'location' => 'sometimes|nullable|string|max:100',
            'category' => ['present', 'nullable', 'string', Rule::in($categories)],
            'amenities' => 'present|array|max:12',
            'amenities.*' => ['required', 'string', 'distinct', Rule::in(array_keys($amenities))],
            'max_price' => 'present|nullable|integer|min:0|max:1000000',
            'duration_days' => 'present|nullable|integer|in:1,7,30,90,365',
            'section' => 'present|nullable|in:men,women,both',
            'sort' => 'required|in:rating,price,distance,best,earliest',
            'duration_minutes' => 'nullable|integer|between:1,1440',
            'slot_budget' => 'nullable|integer|between:0,1000000',
            'radius_km' => 'required|numeric|min:0.1|max:15',
            'use_location' => 'required|boolean',
            'booking_type' => 'present|nullable|in:packages,slots',
            'date' => 'present|nullable|date_format:Y-m-d|after_or_equal:today|before_or_equal:'.now('Asia/Riyadh')->addDays(90)->toDateString(),
            'time' => 'present|nullable|date_format:H:i',
        ];
        $preferences = empty($input['preferences']) ? [] : Validator::make($input['preferences'], $rules)->validate();
        if (! config('ai.providers.openrouter.key') || ! config('ai.assistant_model')) {
            return response()->json(['message' => __('The Mudmar assistant is currently unavailable. Try direct search.')], 503);
        }
        try {
            $saved = $request->user() ? DB::table('assistant_memory')->where('user_id', $request->user()->id)->value('preferences') : null;
            $prompt = json_encode([
                'saved_preferences' => $saved ? Crypt::decryptString($saved) : null,
                'today' => now('Asia/Riyadh')->toDateString(),
                'timezone' => 'Asia/Riyadh',
                'available_amenities' => $amenities,
                'available_categories' => $categories,
                'previous_preferences' => $preferences,
                'conversation_history' => $input['history'] ?? [],
                'pending_question' => $input['pending_question'] ?? null,
                'confirmed_location' => $input['confirmed_location'] ?? null,
                'displayed_places' => $input['displayed_places'] ?? [],
                'last_result' => $input['last_result'] ?? null,
                'user_request' => $input['message'],
            ], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
            $agent = new DiscoveryAssistant;
            $validate = function (array $data) use ($input, $preferences, $rules): array {
                foreach (['search', 'location', 'category', 'section', 'booking_type', 'date', 'time'] as $field) {
                    if (($data[$field] ?? null) === '') {
                        $data[$field] = null;
                    }
                }
                $visibleIds = array_column($input['displayed_places'] ?? [], 'id');
                $validated = Validator::make($data, $rules + ['reply' => 'required|string|max:2000', 'reminder_minutes' => 'nullable|integer|between:1,10080'] + AiConversationProtocol::outputRules($visibleIds))->validate();
                $validated = AiConversationProtocol::normalizeAction($validated);
                if (($preferences['booking_type'] ?? null) === 'slots' && ($validated['booking_type'] ?? null) === 'packages') {
                    $validated['date'] = null;
                    $validated['time'] = null;
                }
                if (($validated['booking_type'] ?? null) === 'slots') {
                    $validated['max_price'] = null;
                    $validated['duration_days'] = null;
                } else {
                    $validated['slot_budget'] = null;
                    $validated['duration_minutes'] = null;
                    if ($validated['sort'] === 'earliest') {
                        $validated['sort'] = 'best';
                    }
                }
                foreach (['duration_minutes', 'slot_budget', 'max_price', 'duration_days', 'reminder_minutes'] as $field) {
                    if (isset($validated[$field])) {
                        $validated[$field] = (int) $validated[$field];
                    }
                }
                $validated['radius_km'] = (float) $validated['radius_km'];
                $validated['use_location'] = true;
                $response = array_intersect_key($validated, array_flip(['reply', 'action', 'question_field', 'intent', 'location_mode', 'selected_place_ids', 'reminder_minutes']));
                $response['search_ready'] = $validated['action'] === 'search_places';
                $response['preferences'] = array_diff_key($validated, $response);
                $response['timezone'] = 'Asia/Riyadh';

                return $response;
            };
            if ($request->header('Accept') === 'application/x-ndjson') {
                return app(AssistantStream::class)->response($agent, $prompt, $validate);
            }

            // Installed clients using the original JSON protocol have closed Dart enums.
            $legacy = $validate($agent->prompt($prompt, provider: 'openrouter', model: config('ai.assistant_model'), timeout: 35)->toArray());
            if (in_array($legacy['preferences']['sort'], ['best', 'earliest'], true)) {
                $legacy['preferences']['sort'] = 'rating';
            }
            if (! in_array($legacy['action'], ['ask_question', 'confirm_location', 'search_places', 'show_results', 'compare_places', 'select_place'], true)) {
                $legacy['action'] = 'show_results';
                $legacy['reply'] = app()->isLocale('en') ? 'Update Mudmar to use this feature.' : 'حدّث تطبيق مضمار لاستخدام هذه الميزة.';
            }
            unset($legacy['preferences']['slot_budget'], $legacy['preferences']['duration_minutes'], $legacy['reminder_minutes']);

            return response()->json($legacy);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json(['message' => __('Unable to complete the request. Try again or use direct search.')], 503);
        }
    }
}
