<?php

namespace App\Services;

use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AiConversationProtocol
{
    public const ACTIONS = ['ask_question', 'confirm_location', 'search_places', 'show_results', 'compare_places', 'select_place', 'my_bookings', 'upcoming', 'repeat_booking', 'reminder', 'availability_alert', 'memberships', 'cancel_booking', 'reschedule'];

    public const QUESTIONS = ['', 'category', 'max_price', 'section', 'amenities', 'booking_type', 'date_time', 'location'];

    public static function contextRules(): array
    {
        return [
            'history' => 'sometimes|array|max:12',
            'history.*' => 'required|array:role,content',
            'history.*.role' => ['required', Rule::in(['user', 'assistant'])],
            'history.*.content' => 'required|string|max:2000',
            'pending_question' => 'nullable|array:field,text',
            'pending_question.field' => ['required_with:pending_question', Rule::in(array_filter(self::QUESTIONS))],
            'pending_question.text' => 'required_with:pending_question|string|max:2000',
            'confirmed_location' => 'nullable|array:id,label,latitude,longitude,source,aliases',
            'confirmed_location.id' => 'required_with:confirmed_location|string|max:255',
            'confirmed_location.label' => 'required_with:confirmed_location|string|max:200',
            'confirmed_location.latitude' => 'required_with:confirmed_location|numeric|between:-90,90',
            'confirmed_location.longitude' => 'required_with:confirmed_location|numeric|between:-180,180',
            'confirmed_location.source' => ['required_with:confirmed_location', Rule::in(['gps', 'google'])],
            'confirmed_location.aliases' => 'sometimes|array|max:5',
            'confirmed_location.aliases.*' => 'string|max:100',
            'displayed_places' => 'sometimes|array|max:10',
            'displayed_places.*' => 'required|array:id,position,name,price,price_period,rating,distance_km,amenities,booking_type,quotes',
            'displayed_places.*.quotes' => 'sometimes|array|list|max:3',
            'displayed_places.*.quotes.*' => 'array:time,price',
            'displayed_places.*.quotes.*.time' => 'required|date_format:H:i',
            'displayed_places.*.quotes.*.price' => 'required|integer|min:0',
            'displayed_places.*.id' => 'required|string|max:100|distinct',
            'displayed_places.*.position' => 'required|integer|between:1,10|distinct',
            'displayed_places.*.name' => 'required|string|max:200',
            'displayed_places.*.price' => 'nullable|integer|min:0',
            'displayed_places.*.price_period' => 'required|string|max:50',
            'displayed_places.*.rating' => 'nullable|numeric|between:0,5',
            'displayed_places.*.distance_km' => 'nullable|numeric|min:0',
            'displayed_places.*.amenities' => 'present|array|max:8',
            'displayed_places.*.amenities.*' => 'string|max:100',
            'displayed_places.*.booking_type' => ['required', Rule::in(['packages', 'slots', 'both'])],
            'last_result' => 'nullable|array:total,filters',
            'last_result.total' => 'required_with:last_result|integer|min:0',
            'last_result.filters' => 'required_with:last_result|array:search,category,amenities,max_price,duration_days,section,sort,radius_km,use_location,booking_type,date,time,location,slot_budget,duration_minutes',
            'last_result.filters.search' => 'nullable|string|max:100',
            'last_result.filters.category' => 'nullable|string|max:100',
            'last_result.filters.location' => 'nullable|string|max:100',
            'last_result.filters.amenities' => 'sometimes|array|max:100',
            'last_result.filters.amenities.*' => 'string|max:100',
            'last_result.filters.max_price' => 'nullable|numeric|between:0,1000000',
            'last_result.filters.duration_days' => 'nullable|integer|in:1,7,30,90,365',
            'last_result.filters.section' => 'nullable|in:men,women,both',
            'last_result.filters.sort' => 'sometimes|in:rating,price,distance,best,earliest',
            'last_result.filters.radius_km' => 'sometimes|numeric|between:0.1,15',
            'last_result.filters.use_location' => 'sometimes|boolean',
            'last_result.filters.booking_type' => 'nullable|in:packages,slots',
            'last_result.filters.slot_budget' => 'nullable|integer|between:0,1000000',
            'last_result.filters.duration_minutes' => 'nullable|integer|between:1,1440',
            'last_result.filters.date' => 'nullable|date_format:Y-m-d',
            'last_result.filters.time' => 'nullable|date_format:H:i',
        ];
    }

    public static function outputRules(array $visibleIds): array
    {
        return [
            'action' => ['required', Rule::in(self::ACTIONS)],
            'question_field' => ['present', Rule::in(self::QUESTIONS)],
            'intent' => ['required', Rule::in(['discover', 'book'])],
            'location_mode' => ['required', Rule::in(['keep', 'current', 'named'])],
            'selected_place_ids' => 'present|array|max:2',
            'selected_place_ids.*' => ['required', 'string', 'distinct', Rule::in($visibleIds)],
        ];
    }

    public static function normalizeAction(array $data): array
    {
        if ($data['action'] === 'ask_question' && $data['question_field'] === '') {
            // A conversational question such as "Which two gyms?" has no
            // search filter to fill. Show it without starting a pending filter.
            $data['action'] = 'show_results';
            $data['selected_place_ids'] = [];
        }
        if ($data['action'] === 'confirm_location' && empty($data['location'])) {
            throw ValidationException::withMessages(['location' => 'A named location is required.']);
        }
        if ($data['action'] === 'confirm_location') {
            $data['location_mode'] = 'named';
        }
        $requiredCount = match ($data['action']) {
            'compare_places' => 2,
            'select_place' => 1,
            default => null,
        };
        if ($requiredCount !== null && count($data['selected_place_ids']) !== $requiredCount) {
            throw ValidationException::withMessages(['selected_place_ids' => 'Choose the required displayed places.']);
        }
        // Allow discovery without forcing an appointment questionnaire.
        if ($data['action'] === 'ask_question' && $data['question_field'] === 'date_time') {
            $data['action'] = 'search_places';
            $data['reply'] = app()->isLocale('en')
                ? 'I will find nearby options first. You can adjust the date and duration.'
                : 'ألقى لك الخيارات القريبة أول، وتقدر تعدّل التاريخ والمدة.';
        }
        if ($data['action'] !== 'ask_question') {
            $data['question_field'] = '';
        }
        if (! in_array($data['action'], ['compare_places', 'select_place', 'show_results'], true)) {
            $data['selected_place_ids'] = [];
        }

        return $data;
    }
}
