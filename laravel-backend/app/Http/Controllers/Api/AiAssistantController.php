<?php

namespace App\Http\Controllers\Api;

use App\Ai\Agents\DiscoveryAssistant;
use App\Http\Controllers\Controller;
use App\Models\Amenity;
use App\Models\Category;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Throwable;

class AiAssistantController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $input = $request->validate([
            'message' => 'required|string|max:2000',
            'preferences' => 'sometimes|array',
        ]);
        $amenities = Amenity::query()->orderBy('id')->limit(200)->get()->mapWithKeys(fn (Amenity $amenity) => [$amenity->slug => $amenity->localizedName()])->all();
        $categories = Category::query()->where('is_active', true)->orderBy('id')->limit(100)->get()->map(fn (Category $category) => $category->localizedName())->all();
        $rules = [
            'search' => 'present|nullable|string|max:100',
            'location' => 'sometimes|nullable|string|max:100',
            'category' => ['present', 'nullable', 'string', Rule::in($categories)],
            'amenities' => 'present|array|max:100',
            'amenities.*' => ['required', 'string', 'distinct', Rule::in(array_keys($amenities))],
            'max_price' => 'present|nullable|integer|min:0|max:1000000',
            'duration_days' => 'present|nullable|integer|in:1,7,30,90,365',
            'section' => 'present|nullable|in:men,women,both',
            'sort' => 'required|in:rating,price,distance',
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
            $response = (new DiscoveryAssistant)->prompt(json_encode([
                'today' => now('Asia/Riyadh')->toDateString(),
                'timezone' => 'Asia/Riyadh',
                'available_amenities' => $amenities,
                'available_categories' => $categories,
                'previous_preferences' => $preferences,
                'user_request' => $input['message'],
            ], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), provider: 'openrouter', model: config('ai.assistant_model'), timeout: 35);
            $data = $response->toArray();
            foreach (['search', 'location', 'category', 'section', 'booking_type', 'date', 'time'] as $field) {
                if (($data[$field] ?? null) === '') {
                    $data[$field] = null;
                }
            }
            $validated = Validator::make($data, $rules + ['reply' => 'required|string|max:2000', 'search_ready' => 'required|boolean'])->validate();
            if (($validated['booking_type'] ?? null) === 'slots') {
                $validated['max_price'] = null;
                $validated['duration_days'] = null;
            }
            $validated['use_location'] = true;
            $reply = $validated['reply'];
            $ready = $validated['search_ready'] && ! str_contains($reply, '?') && ! str_contains($reply, '؟');
            unset($validated['reply'], $validated['search_ready']);

            return response()->json(['reply' => $reply, 'search_ready' => $ready, 'preferences' => $validated, 'timezone' => 'Asia/Riyadh']);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json(['message' => __('Unable to complete the request. Try again or use direct search.')], 503);
        }
    }
}
