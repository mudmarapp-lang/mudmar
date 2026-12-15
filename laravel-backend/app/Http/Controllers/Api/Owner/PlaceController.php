<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\Amenity;
use App\Models\Organization;
use App\Models\Place;
use App\Services\OwnerAccessService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class PlaceController extends Controller
{
    public function __construct(private OwnerAccessService $access) {}

    public function index(Request $request, Organization $organization): LengthAwarePaginator
    {
        $this->access->authorize($request->user(), $organization, 'places.view');
        $page = $this->access->pagination($request);
        $filters = $request->validate(['status' => ['nullable', Rule::in(['draft', 'published', 'archived'])], 'sort' => 'sometimes|in:id,name', 'direction' => 'sometimes|in:asc,desc']);

        return $this->access->places($request->user(), $organization)
            ->when($page['search'], fn ($q, $search) => $q->where(fn ($q) => $q->where('name', 'ilike', '%'.$search.'%')->orWhere('district', 'ilike', '%'.$search.'%')))
            ->when($filters['status'] ?? null, fn ($q, $status) => $q->where('status', $status))
            ->orderBy($filters['sort'] ?? 'id', $filters['direction'] ?? 'asc')->orderBy('id')
            ->paginate($page['per_page'])->withQueryString();
    }

    public function show(Request $request, Organization $organization, Place $place): JsonResponse
    {
        $this->access->authorize($request->user(), $organization, 'places.view', $place);

        return response()->json($place->load('category'));
    }

    public function store(Request $request, Organization $organization): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'places.manage', organizationWide: true);
            abort_if($request->hasAny(['amenity_add_ids', 'amenity_remove_ids', 'expected_version']), 422);
            $data = $this->validated($request, true);
            $request->validate(['amenity_add_ids' => 'prohibited', 'amenity_remove_ids' => 'prohibited', 'expected_version' => 'prohibited']);
            $amenities = $data['amenity_ids'] ?? [];
            unset($data['amenity_ids']);
            $place = Place::create($data + ['organization_id' => $organization->id, 'slug' => Str::slug($data['name']).'-'.Str::lower(Str::random(12)), 'timezone' => 'Asia/Riyadh']);
            $place->amenities()->sync($amenities);

            return response()->json($place->fresh()->load('category'), 201);
        });
    }

    public function update(Request $request, Organization $organization, Place $place): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $place): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'places.manage', $place);
            $place = Place::whereKey($place->id)->lockForUpdate()->firstOrFail();
            abort_if($request->has('amenity_ids') && $request->hasAny(['amenity_add_ids', 'amenity_remove_ids']), 422);
            $data = $this->validated($request);
            if (isset($data['expected_version'])) {
                abort_unless((int) $data['expected_version'] === $place->content_version, 409, 'Place content changed. Reload before saving.');
            }
            unset($data['expected_version']);
            if (array_key_exists('amenity_ids', $data)) {
                $place->amenities()->sync($data['amenity_ids']);
                unset($data['amenity_ids']);
            }
            $add = $data['amenity_add_ids'] ?? [];
            $remove = $data['amenity_remove_ids'] ?? [];
            unset($data['amenity_add_ids'], $data['amenity_remove_ids']);
            abort_if(array_intersect($add, $remove) !== [], 422, 'An amenity cannot be added and removed together.');
            $place->amenities()->detach($remove);
            $place->amenities()->syncWithoutDetaching($add);
            if ($place->amenities()->count() > 100) {
                throw ValidationException::withMessages(['amenity_add_ids' => 'A place may have at most 100 amenities.']);
            }
            $data['content_version'] = $place->content_version + 1;
            $place->update($data);

            return response()->json($place->fresh()->load('category'));
        });
    }

    public function amenityOptions(Request $request, Organization $organization, Place $place): LengthAwarePaginator
    {
        $this->access->authorize($request->user(), $organization, 'places.view', $place);
        $page = $this->access->pagination($request);

        return Amenity::query()->withExists(['places as selected' => fn ($q) => $q->where('places.id', $place->id)])
            ->when($page['search'], fn ($q, $search) => $q->where(fn ($q) => $q->where('name', 'ilike', '%'.$search.'%')->orWhere('name_en', 'ilike', '%'.$search.'%')))
            ->orderBy('id')->paginate($page['per_page'])->withQueryString();
    }

    /** @return array<string, mixed> */
    private function validated(Request $request, bool $creating = false): array
    {
        $required = $creating ? 'required' : 'sometimes';

        return $request->validate([
            'name' => $required.'|string|max:255',
            'category_id' => [$required, 'integer', Rule::exists('categories', 'id')->where('is_active', true)],
            'city' => $required.'|string|max:255',
            'district' => 'sometimes|nullable|string|max:255',
            'address' => $required.'|string|max:255',
            'description' => 'sometimes|nullable|string|max:10000',
            'latitude' => 'sometimes|nullable|numeric|between:-90,90',
            'longitude' => 'sometimes|nullable|numeric|between:-180,180',
            'phone' => 'sometimes|nullable|string|max:30', 'whatsapp' => 'sometimes|nullable|string|max:30',
            'section' => ['sometimes', Rule::in(['men', 'women', 'both'])],
            'booking_type' => ['sometimes', Rule::in(['packages', 'slots', 'both'])],
            'status' => ['sometimes', Rule::in(['draft', 'published', 'archived'])],
            'cancellation_notice_hours' => 'sometimes|integer|min:0|max:8760',
            'amenity_ids' => 'sometimes|array|max:100',
            'amenity_ids.*' => 'integer|distinct|exists:amenities,id',
            'expected_version' => 'sometimes|integer|min:1',
            'amenity_add_ids' => 'sometimes|array|max:100|prohibits:amenity_ids',
            'amenity_add_ids.*' => 'integer|distinct|exists:amenities,id',
            'amenity_remove_ids' => 'sometimes|array|max:100|prohibits:amenity_ids',
            'amenity_remove_ids.*' => 'integer|distinct|exists:amenities,id',
            'content_version' => 'prohibited',
            'organization_id' => 'prohibited', 'slug' => 'prohibited', 'timezone' => 'prohibited',
            'is_recommended' => 'prohibited', 'rating_sum' => 'prohibited', 'avg_rating' => 'prohibited', 'total_reviews' => 'prohibited', 'visit_count' => 'prohibited',
        ]);
    }
}
