<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Amenity;
use App\Models\Category;
use App\Models\Place;
use App\Models\Resource;
use App\Services\AvailabilityService;
use App\Services\VenueCatalog;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\Crypt;

class PlaceController extends Controller
{
    public function __construct(private VenueCatalog $venues) {}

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
        $data = $request->validate($this->filters());

        return $this->venues->catalog($data, $request->user('sanctum'))->paginate($data['per_page'] ?? 10)->withQueryString();
    }

    private function filters(): array
    {
        return [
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
        ];
    }

    public function assistant(Request $request): array
    {
        $data = $request->validate([
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
            'radius_km' => 'required|numeric|between:0.1,15',
            'per_page' => 'sometimes|integer|between:1,10',
            'amenities' => 'sometimes|array|max:12',
            'sort' => 'sometimes|in:rating,price,distance,earliest,best',
            'slot_date' => 'required_if:booking_type,slots|date_format:Y-m-d|after_or_equal:'.now('Asia/Riyadh')->toDateString().'|before_or_equal:'.now('Asia/Riyadh')->addDays(90)->toDateString(),
            'slot_time' => 'sometimes|date_format:H:i',
            'duration_minutes' => 'sometimes|integer|between:1,1440',
            'slot_budget' => 'sometimes|integer|between:0,1000000',
        ] + $this->filters());
        $timed = ($data['booking_type'] ?? null) === 'slots';
        if ($timed) {
            unset($data['min_price'],$data['max_price'],$data['duration_days']);
        } else {
            unset($data['slot_date'],$data['slot_time'],$data['duration_minutes'],$data['slot_budget']);
        }
        $user = $request->user();
        $page = $this->venues->catalog($data, $user)->paginate($data['per_page'] ?? 5);
        $result = $page->toArray();
        if ($page->total() === 0 && $page->currentPage() === 1) {
            $result['alternatives'] = $this->venues->alternatives($data, $user);
            if ($timed && CarbonImmutable::parse($data['slot_date'].' '.($data['slot_time'] ?? '23:59'), 'Asia/Riyadh')->isFuture()) {
                $result['watch'] = Crypt::encrypt(['filters' => $data, 'user' => $user->id, 'expires' => now()->addHour()->timestamp]);
            }
        }

        return $result;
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
