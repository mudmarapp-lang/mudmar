<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Place;
use App\Models\Resource;
use App\Services\AvailabilityService;
use Illuminate\Http\Request;

class PlaceController extends Controller
{
    public function categories()
    {
        return Category::where('is_active', true)->orderBy('sort_order')->get();
    }

    public function index(Request $request)
    {
        $data = $request->validate([
            'category_id' => 'nullable|integer',
            'search' => 'nullable|string|max:100',
            'booking_type' => 'nullable|in:packages,slots,both',
            'latitude' => 'nullable|required_with:longitude,radius_km|numeric|between:-90,90',
            'longitude' => 'nullable|required_with:latitude,radius_km|numeric|between:-180,180',
            'radius_km' => 'nullable|numeric|min:0.1|max:200',
        ]);

        $query = Place::where('status', 'published')
            ->whereHas('organization', fn ($q) => $q->where('is_active', true))
            ->with(['category', 'images'])
            ->when($data['category_id'] ?? null, fn ($q, $id) => $q->where('category_id', $id))
            ->when($data['booking_type'] ?? null, fn ($q, $type) => $q->whereIn('booking_type', [$type, 'both']))
            ->when($data['search'] ?? null, fn ($q, $term) => $q->where('name', 'ilike', '%'.$term.'%'));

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
            $query->orderBy('distance_km');
        }

        return $query->orderBy('id')->paginate(20);
    }

    public function show(Place $place)
    {
        abort_unless($place->status === 'published' && $place->organization->is_active, 404);

        return $place->load(['category', 'images' => fn ($q) => $q->orderBy('sort_order'), 'amenities', 'openingHours', 'packages' => fn ($q) => $q->where('is_active', true), 'resources' => fn ($q) => $q->where('is_active', true), 'reviews' => fn ($q) => $q->where('status', 'published')->latest()->limit(10)]);
    }

    public function availability(Request $request, Resource $resource, AvailabilityService $service)
    {
        abort_unless($resource->is_active && $resource->place->status === 'published' && $resource->place->organization->is_active, 404);
        $data = $request->validate(['date' => 'required|date_format:Y-m-d', 'duration_minutes' => 'required|integer|min:1|max:1440']);

        return ['timezone' => 'Asia/Riyadh', 'currency' => 'SAR', 'slots' => $service->slots($resource, $data['date'], (int) $data['duration_minutes'])];
    }
}
