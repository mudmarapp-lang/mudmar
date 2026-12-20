<?php

namespace App\Services;

use App\Models\Place;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Validation\ValidationException;

class VenueCatalog
{
    public function __construct(private CourtSearch $courts) {}

    public function alternatives(array $data, User $user): array
    {
        $changes = [];
        $budget = isset($data['slot_date']) ? 'slot_budget' : 'max_price';
        if (isset($data[$budget]) && $data[$budget] < 1000000) {
            $unlimited = $data;
            unset($unlimited[$budget]);
            $first = $this->catalog([...$unlimited, 'sort' => 'price'], $user)->first();
            $price = $first?->slot_price ?? $first?->packages->first()?->price_riyal;
            if ($price !== null && $price > $data[$budget] && $price <= 1000000) {
                $changes[$budget] = (int) $price;
            }
        }
        if (isset($data['slot_time'])) {
            $changes['slot_time'] = null;
        }
        if ($data['radius_km'] < 15) {
            $changes['radius_km'] = 15;
        }
        foreach (array_slice($data['amenities'] ?? [], 0, 3) as $slug) {
            $changes['without_'.$slug] = $slug;
        }
        $options = [];
        foreach ($changes as $key => $value) {
            $candidate = $data;
            if (str_starts_with($key, 'without_')) {
                $candidate['amenities'] = array_diff($data['amenities'], [$value]);
            } else {
                $candidate[$key] = $value;
            }
            $count = $this->catalog($candidate, $user)->count();
            if ($count > 0) {
                $options[$key] = ['value' => $value, 'total' => $count];
            }
            if (count($options) === 3) {
                break;
            }
        }

        return $options;
    }

    public function catalog(array $data, ?User $customer): Builder
    {
        if (isset($data['min_price'], $data['max_price']) && $data['max_price'] < $data['min_price']) {
            throw ValidationException::withMessages(['max_price' => 'The maximum price must be at least the minimum price.']);
        }

        $query = Place::where('status', 'published')
            ->whereHas('organization', fn ($q) => $q->where('is_active', true))
            ->with(['category', 'images', 'amenities', 'openingHours', 'packages' => fn ($q) => $q->where('is_active', true)->orderBy('price_riyal')->orderBy('id')->limit(1)])
            ->when($data['recommended'] ?? false, fn ($q) => $q->where('is_recommended', true))
            ->when($data['category_id'] ?? null, fn ($q, $id) => $q->where('category_id', $id))
            ->when($data['booking_type'] ?? null, fn ($q, $type) => $q->whereIn('booking_type', [$type, 'both']))
            ->when($data['search'] ?? null, fn ($q, $term) => $q->where(fn ($search) => $search
                ->where('name', 'ilike', '%'.$term.'%')->orWhere('district', 'ilike', '%'.$term.'%')->orWhere('city', 'ilike', '%'.$term.'%')));

        foreach ($data['amenities'] ?? [] as $slug) {
            $query->whereHas('amenities', fn ($amenities) => $amenities->where('slug', $slug));
        }
        if (isset($data['section'])) {
            $query->where('section', $data['section']);
        }
        if (isset($data['min_rating'])) {
            $query->where('avg_rating', '>=', $data['min_rating']);
        }
        $matchingPackage = static function ($packages) use ($data) {
            $packages->where('is_active', true)
                ->when(isset($data['min_price']), fn ($q) => $q->where('price_riyal', '>=', $data['min_price']))
                ->when(isset($data['max_price']), fn ($q) => $q->where('price_riyal', '<=', $data['max_price']))
                ->when(isset($data['duration_days']), fn ($q) => $q->where('benefit_type', 'period_access')->where('validity_days', $data['duration_days']));
        };
        if (isset($data['min_price']) || isset($data['max_price']) || isset($data['duration_days'])) {
            $query->whereHas('packages', $matchingPackage);
            $query->with(['packages' => function ($packages) use ($matchingPackage) {
                $matchingPackage($packages);
                $packages->orderBy('price_riyal')->orderBy('id')->limit(1);
            }]);
        }
        if ($data['open_24_hours'] ?? false) {
            for ($day = 0; $day < 7; $day++) {
                $query->whereHas('openingHours', fn ($hours) => $hours->where('weekday', $day)
                    ->where('opens_at', '00:00:00')->where('closes_at', '>=', '23:59:00'));
            }
        }

        if ($data['open_now'] ?? false) {
            $now = CarbonImmutable::now('Asia/Riyadh');
            $query->whereHas('openingHours', fn ($hours) => $hours->where('weekday', $now->dayOfWeek)
                ->where('opens_at', '<=', $now->format('H:i:s'))->where('closes_at', '>', $now->format('H:i:s')));
        }

        if (isset($data['latitude'], $data['longitude'])) {
            $distance = '6371.0088 * acos(least(1.0, greatest(-1.0, '
                .'cos(radians(?)) * cos(radians(latitude::double precision)) '
                .'* cos(radians(longitude::double precision) - radians(?)) '
                .'+ sin(radians(?)) * sin(radians(latitude::double precision)))))';
            $bindings = [(float) $data['latitude'], (float) $data['longitude'], (float) $data['latitude']];
            $query->whereNotNull('latitude')->whereNotNull('longitude')
                ->select('places.*')->selectRaw("$distance as distance_km", $bindings);
            if (isset($data['radius_km'])) {
                $query->whereRaw("($distance) <= ?", [...$bindings, (float) $data['radius_km']]);
            }

        }

        $sort = $data['sort'] ?? (isset($data['latitude'], $data['longitude']) ? 'distance' : 'rating');
        if (isset($data['slot_date'])) {
            $this->courts->apply($query, $data);
        }
        if ($sort === 'best' && isset($distance)) {
            // Five prior ratings at 3 stars temper small samples. Ten km costs one star.
            $query->orderByRaw("(coalesce(avg_rating,0)*total_reviews+15)/(total_reviews+5.0) - ($distance)*0.1 DESC", $bindings);
        } elseif ($sort === 'earliest' && isset($data['slot_date'])) {
            $query->orderBy('first_slot');
        } elseif ($sort === 'price' && isset($data['slot_date'])) {
            $query->orderBy('slot_price');
        } elseif ($sort === 'visits') {
            $query->orderByDesc('visit_count');
        } elseif ($sort === 'rating') {
            $query->orderByRaw('avg_rating DESC NULLS LAST')->orderByDesc('total_reviews');
        } elseif ($sort === 'price') {
            $query->withMin(['packages as min_price_riyal' => $matchingPackage], 'price_riyal')
                ->orderByRaw('min_price_riyal ASC NULLS LAST');
        } elseif (isset($data['latitude'], $data['longitude'])) {
            $query->orderBy('distance_km');
        }

        if ($data['favorites_only'] ?? false) {
            abort_unless($customer?->is_active, 401);
            $query->whereHas('favorites', fn ($favorites) => $favorites->where('user_id', $customer->id));
        }
        $query->withExists(['favorites as favorited' => fn ($q) => $q->where('user_id', $customer?->is_active ? $customer->id : null)]);

        return $query->orderBy('places.id');
    }
}
