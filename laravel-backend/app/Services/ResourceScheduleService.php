<?php

namespace App\Services;

use App\Models\Resource;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;

class ResourceScheduleService
{
    public function defaults(Resource $r): array
    {
        $first = $r->availabilityRules()->orderBy('weekday')->orderBy('starts_at')->first();
        $prices = $r->priceRules()->whereIn('duration_minutes', [15, 60, 90, 120])->orderBy('starts_at')->orderBy('id')->limit(56)->get();
        $evening = $prices->pluck('starts_at')->unique()->count() > 1;
        $data = ['weekdays' => $r->availabilityRules()->distinct()->limit(7)->pluck('weekday')->all() ?: range(0, 6), 'opens_at' => substr($first?->starts_at ?? '08:00', 0, 5), 'closes_at' => substr($first?->ends_at ?? '23:00', 0, 5), 'durations' => $r->bookingOptions()->where('is_active', true)->whereIn('duration_minutes', [15, 60, 90, 120])->orderBy('duration_minutes')->limit(4)->pluck('duration_minutes')->all() ?: [60, 90], 'evening_prices' => $evening, 'evening_start' => '19:00'];
        foreach ([15, 60, 90, 120] as $d) {
            $rows = $prices->where('duration_minutes', $d);
            $data['price_'.$d] = $rows->first()?->price_riyal ?? 0;
            $data['evening_price_'.$d] = $rows->last()?->price_riyal ?? 0;
            if ($evening) {
                $data['evening_start'] = substr($rows->last()?->starts_at ?? '19:00', 0, 5);
            }
        }

        return $data;
    }

    public function save(Resource $resource, array $data): void
    {
        $user = auth()->user();
        abort_unless($user && $user->is_active, 403);
        if (! $user->is_admin) {
            app(OwnerAccessService::class)->authorize($user, $resource->place->organization, 'resources.manage', $resource->place);
        }
        $base = Validator::make($data, [
            'weekdays' => 'required|array|min:1|max:7',
            'weekdays.*' => 'integer|between:0,6|distinct',
            'durations' => 'required|array|min:1|max:4',
            'durations.*' => ['integer', Rule::in([15, 60, 90, 120]), 'distinct'],
            'evening_prices' => 'sometimes|boolean',
        ])->validate();
        $durations = array_map('intval', $base['durations']);
        $evening = (bool) ($base['evening_prices'] ?? false);
        $rules = ['weekdays' => ['required', 'array', 'min:1'], 'weekdays.*' => ['integer', 'between:0,6', 'distinct'], 'durations' => ['required', 'array', 'min:1'], 'durations.*' => ['integer', Rule::in([15, 60, 90, 120]), 'distinct'], 'opens_at' => ['required', 'date_format:H:i'], 'closes_at' => ['required', 'date_format:H:i', 'after:opens_at'], 'evening_start' => [Rule::requiredIf($evening), 'nullable', 'date_format:H:i']];
        foreach ([15, 60, 90, 120] as $d) {
            $rules['price_'.$d] = [Rule::requiredIf(in_array($d, $durations)), 'nullable', 'integer', 'min:0', 'regex:/^\d+$/D'];
            $rules['evening_price_'.$d] = [Rule::requiredIf($evening && in_array($d, $durations)), 'nullable', 'integer', 'min:0', 'regex:/^\d+$/D'];
        }
        $v = Validator::make($data, $rules);
        $v->after(function ($v) use ($data, $evening) {
            if ($evening && (($data['evening_start'] ?? '') <= ($data['opens_at'] ?? '') || ($data['evening_start'] ?? '') >= ($data['closes_at'] ?? ''))) {
                $v->errors()->add('evening_start', __('ux.schedule_unavailable'));
            }
        });
        $v->validate();
        DB::transaction(function () use ($resource, $data, $durations, $evening) {
            $r = Resource::query()->lockForUpdate()->findOrFail($resource->id);
            $r->availabilityRules()->delete();
            $r->bookingOptions()->delete();
            $r->priceRules()->delete();
            foreach ($durations as $d) {
                $r->bookingOptions()->create(['duration_minutes' => $d, 'is_active' => true]);
            }
            foreach ($data['weekdays'] as $day) {
                $r->availabilityRules()->create(['weekday' => (int) $day, 'starts_at' => $data['opens_at'], 'ends_at' => $data['closes_at']]);
                foreach ($durations as $d) {
                    $r->priceRules()->create(['weekday' => (int) $day, 'starts_at' => $data['opens_at'], 'ends_at' => $evening ? $data['evening_start'] : $data['closes_at'], 'duration_minutes' => $d, 'price_riyal' => $data['price_'.$d]]);
                    if ($evening) {
                        $r->priceRules()->create(['weekday' => (int) $day, 'starts_at' => $data['evening_start'], 'ends_at' => $data['closes_at'], 'duration_minutes' => $d, 'price_riyal' => $data['evening_price_'.$d]]);
                    }
                }
            }
        });
    }
}
