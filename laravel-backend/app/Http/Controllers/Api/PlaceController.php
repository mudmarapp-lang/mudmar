<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Amenity;
use App\Models\Category;
use App\Models\Place;
use App\Models\Resource;
use App\Services\AvailabilityService;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Validation\ValidationException;

class PlaceController extends Controller
{
    public function amenities(Request $request): LengthAwarePaginator
    {
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:100', 'search' => 'nullable|string|max:100']);

        return Amenity::query()->select(['id', 'name', 'name_en', 'slug'])->when($data['search'] ?? null, fn ($q, $search) => $q->where(fn ($q) => $q->where('name', 'ilike', '%'.$search.'%')->orWhere('name_en', 'ilike', '%'.$search.'%')))->orderBy('id')
            ->paginate($data['per_page'] ?? 100)->withQueryString();
    }

    public function categories(Request $request)
    {
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:100', 'search' => 'nullable|string|max:100']);

        return Category::where('is_active', true)->when($data['search'] ?? null, fn ($q, $search) => $q->where('name', 'ilike', '%'.$search.'%'))->orderBy('sort_order')->orderBy('id')->paginate($data['per_page'] ?? 100)->withQueryString();
    }

    public function index(Request $request)
    {
        $data = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:50',
            'sort' => 'sometimes|in:distance,rating,price,visits',
            'recommended' => 'sometimes|boolean',
            'favorites_only' => 'sometimes|boolean',
            'open_now' => 'sometimes|boolean',
            'amenities' => 'sometimes|array|max:100',
            'amenities.*' => 'required|string|max:80|distinct',
            'section' => 'nullable|in:women,men,both',
            'min_rating' => 'nullable|numeric|between:0,5',
            'min_price' => 'nullable|integer|min:0|max:1000000',
            'max_price' => 'nullable|integer|min:0|max:1000000',
            'duration_days' => 'nullable|integer|in:1,7,30,90,365',
            'open_24_hours' => 'sometimes|boolean',
            'category_id' => 'nullable|integer',
            'search' => 'nullable|string|max:100',
            'booking_type' => 'nullable|in:packages,slots,both',
            'latitude' => 'nullable|required_with:longitude,radius_km|required_if:sort,distance|numeric|between:-90,90',
            'longitude' => 'nullable|required_with:latitude,radius_km|required_if:sort,distance|numeric|between:-180,180',
            'radius_km' => 'nullable|numeric|min:0.1|max:200',
        ]);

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
        if ($sort === 'visits') {
            $query->orderByDesc('visit_count');
        } elseif ($sort === 'rating') {
            $query->orderByRaw('avg_rating DESC NULLS LAST')->orderByDesc('total_reviews');
        } elseif ($sort === 'price') {
            $query->withMin(['packages as min_price_riyal' => $matchingPackage], 'price_riyal')
                ->orderByRaw('min_price_riyal ASC NULLS LAST');
        } elseif (isset($data['latitude'], $data['longitude'])) {
            $query->orderBy('distance_km');
        }

        $customer = $request->user('sanctum');
        if ($data['favorites_only'] ?? false) {
            abort_unless($customer?->is_active, 401);
            $query->whereHas('favorites', fn ($favorites) => $favorites->where('user_id', $customer->id));
        }
        $query->withExists(['favorites as favorited' => fn ($q) => $q->where('user_id', $customer?->is_active ? $customer->id : null)]);

        return $query->orderBy('id')->paginate($data['per_page'] ?? 10)->withQueryString();
    }

    public function show(Request $request, Place $place)
    {
        abort_unless($place->status === 'published' && $place->organization->is_active, 404);

        $customer = $request->user('sanctum');
        $place->loadExists(['favorites as favorited' => fn ($q) => $q->where('user_id', $customer?->is_active ? $customer->id : null)]);

        return $place->loadCount(['images', 'packages' => fn ($q) => $q->where('is_active', true)])->load(['category', 'images' => fn ($q) => $q->orderBy('sort_order')->orderBy('id')->limit(3), 'amenities', 'openingHours', 'packages' => fn ($q) => $q->where('is_active', true)->orderBy('price_riyal')->orderBy('id')->limit(3), 'resources' => fn ($q) => $q->where('is_active', true)->orderBy('id')->limit(1), 'reviews' => fn ($q) => $q->where('status', 'published')->latest()->limit(10)]);
    }

    public function collection(Request $request, Place $place, string $collection)
    {
        abort_unless($place->status === 'published' && $place->organization->is_active, 404);
        $data = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:50',
            'latitude' => 'nullable|required_with:longitude|numeric|between:-90,90',
            'longitude' => 'nullable|required_with:latitude|numeric|between:-180,180',
        ]);
        $query = match ($collection) {
            'packages' => $place->packages()->where('is_active', true)->orderBy('price_riyal'),
            'images' => $place->images()->orderBy('sort_order'),
            'resources' => $place->resources()->where('is_active', true)->with(['bookingOptions' => fn ($q) => $q->where('is_active', true)->orderBy('duration_minutes')->limit(50)]),
            'reviews' => $place->reviews()->where('status', 'published')->latest(),
            'branches' => Place::query()->where('organization_id', $place->organization_id)->where('status', 'published')->with('openingHours'),
            default => abort(404),
        };
        if ($collection === 'branches' && isset($data['latitude'], $data['longitude'])) {
            $query->select('places.*')->selectRaw('6371.0088 * acos(least(1.0, greatest(-1.0, cos(radians(?)) * cos(radians(latitude::double precision)) * cos(radians(longitude::double precision) - radians(?)) + sin(radians(?)) * sin(radians(latitude::double precision))))) as distance_km', [$data['latitude'], $data['longitude'], $data['latitude']])->orderByRaw('distance_km ASC NULLS LAST');
        }

        return $query->orderBy('id')->paginate($data['per_page'] ?? 10)->withQueryString();
    }

    public function visit(Place $place): array
    {
        abort_unless($place->status === 'published' && $place->organization->is_active, 404);
        Place::whereKey($place->id)->increment('visit_count');

        return ['visit_count' => $place->fresh()->visit_count];
    }

    public function availability(Request $request, Resource $resource, AvailabilityService $service)
    {
        abort_unless($resource->is_active && $resource->place->status === 'published' && $resource->place->organization->is_active, 404);
        $data = $request->validate(['date' => 'required|date_format:Y-m-d', 'duration_minutes' => 'required|integer|min:1|max:1440', 'page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:50']);

        $slots = $service->slots($resource, $data['date'], (int) $data['duration_minutes']);
        $page = (int) ($data['page'] ?? 1);
        $perPage = (int) ($data['per_page'] ?? 12);
        $paginator = new LengthAwarePaginator(array_slice($slots, ($page - 1) * $perPage, $perPage), count($slots), $perPage, $page, ['path' => $request->url(), 'query' => $request->query()]);

        return array_merge($paginator->toArray(), ['timezone' => 'Asia/Riyadh', 'currency' => 'SAR', 'slots' => $paginator->items()]);
    }
}
