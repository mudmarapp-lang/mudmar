<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use App\Models\PlaceImage;
use App\Models\Resource;
use App\Services\BookingLifecycle;
use App\Services\OwnerAccessService;
use App\Services\OwnerOperationsService;
use App\Services\ResourceScheduleService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class PlaceContentController extends Controller
{
    public function __construct(private OwnerAccessService $access) {}

    public function index(Request $request, Organization $organization, Place $place, string $collection): LengthAwarePaginator
    {
        $permissions = ['resources' => 'resources.view', 'packages' => 'packages.view', 'images' => 'places.view', 'hours' => 'places.view', 'amenities' => 'places.view', 'reviews' => 'reviews.view', 'bookings' => 'bookings.view'];
        abort_unless(isset($permissions[$collection]), 404);
        $this->access->authorize($request->user(), $organization, $permissions[$collection], $place);
        $page = $this->access->pagination($request);
        $filters = $request->validate(['weekday' => 'sometimes|integer|between:0,6', 'is_active' => 'sometimes|boolean', 'status' => 'sometimes|string|max:30', 'type' => 'sometimes|in:package,slot', 'from' => 'sometimes|date_format:Y-m-d', 'to' => 'sometimes|date_format:Y-m-d|after_or_equal:from']);
        $relation = $collection === 'hours' ? 'openingHours' : $collection;
        $query = $place->{$relation}();
        $idColumn = $query->getRelated()->qualifyColumn('id');
        if (in_array($collection, ['resources', 'packages'], true)) {
            $query->when($page['search'], fn ($q, $search) => $q->where('name', 'ilike', '%'.$search.'%'))
                ->when(array_key_exists('is_active', $filters), fn ($q) => $q->where('is_active', $filters['is_active']));
        }
        if (in_array($collection, ['reviews', 'bookings'], true)) {
            $query->when($filters['status'] ?? null, fn ($q, $status) => $collection === 'bookings' ? app(BookingLifecycle::class)->filterStatus($q, $status) : $q->where('status', $status))
                ->when($filters['from'] ?? null, fn ($q, $from) => $q->whereDate('created_at', '>=', $from))
                ->when($filters['to'] ?? null, fn ($q, $to) => $q->whereDate('created_at', '<=', $to));
        }
        if ($collection === 'bookings') {
            $request->validate(['status' => 'sometimes|in:pending,confirmed,completed,cancelled,expired']);
            $query->with(['place.category', 'user', 'slotBooking.resource', 'packageBooking.customerPackage'])->when($filters['type'] ?? null, fn ($q, $type) => $q->where('type', $type));
        }
        if ($collection === 'images') {
            $query->orderBy('sort_order');
        }
        if ($collection === 'hours') {
            $query->when(array_key_exists('weekday', $filters), fn ($q) => $q->where('weekday', $filters['weekday']))->orderBy('weekday')->orderBy('opens_at');
        }

        $result = $query->orderBy($idColumn)->paginate($page['per_page'])->withQueryString();

        return $collection === 'bookings' ? $result->through(fn ($booking) => app(OwnerOperationsService::class)->summary($booking, $request->user())) : $result;
    }

    public function resource(Request $request, Organization $organization, Place $place, Resource $resource): JsonResponse
    {
        $this->access->authorize($request->user(), $organization, 'resources.view', $place);
        abort_unless($resource->place_id === $place->id, 404);

        return response()->json($resource);
    }

    public function saveResource(Request $request, Organization $organization, Place $place, ?Resource $resource = null): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $place, $resource): JsonResponse {
            $this->write($request, $organization, $place, 'resources.manage');
            abort_unless(in_array($place->booking_type, ['slots', 'both'], true), 422);
            abort_if($resource && $resource->place_id !== $place->id, 404);
            $data = $request->validate(['name' => 'required|string|max:255', 'slot_interval_minutes' => ['required', 'integer', Rule::in([15, 30, 60])], 'is_active' => 'required|boolean', 'place_id' => 'prohibited']);
            $creating = $resource === null;
            $resource ??= $place->resources()->make();
            $resource->fill($data)->save();

            return response()->json($resource->fresh(), $creating ? 201 : 200);
        });
    }

    public function schedule(Request $request, Organization $organization, Place $place, Resource $resource, ResourceScheduleService $schedules): JsonResponse
    {
        $this->access->authorize($request->user(), $organization, 'resources.view', $place);
        abort_unless($resource->place_id === $place->id, 404);

        return response()->json($schedules->defaults($resource));
    }

    public function saveSchedule(Request $request, Organization $organization, Place $place, Resource $resource, ResourceScheduleService $schedules): Response
    {
        return DB::transaction(function () use ($request, $organization, $place, $resource, $schedules): Response {
            $this->write($request, $organization, $place, 'resources.manage');
            abort_unless($resource->place_id === $place->id, 404);
            $schedules->save($resource, $request->all());

            return response()->noContent();
        });
    }

    public function exceptions(Request $request, Organization $organization, Place $place, Resource $resource): LengthAwarePaginator
    {
        $this->access->authorize($request->user(), $organization, 'resources.view', $place);
        abort_unless($resource->place_id === $place->id, 404);
        $page = $this->access->pagination($request);

        return $resource->availabilityExceptions()->orderBy('date')->orderBy('id')->paginate($page['per_page'])->withQueryString();
    }

    public function saveException(Request $request, Organization $organization, Place $place, Resource $resource): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $place, $resource): JsonResponse {
            $this->write($request, $organization, $place, 'resources.manage');
            abort_unless($resource->place_id === $place->id, 404);
            $data = $request->validate([
                'date' => 'required|date_format:Y-m-d', 'is_closed' => 'required|boolean',
                'starts_at' => 'required_if:is_closed,false|nullable|date_format:H:i',
                'ends_at' => 'required_if:is_closed,false|nullable|date_format:H:i|after:starts_at',
                'reason' => 'nullable|string|max:255',
            ]);
            if ($data['is_closed']) {
                $data['starts_at'] = $data['ends_at'] = null;
            }
            $record = $resource->availabilityExceptions()->updateOrCreate(['date' => $data['date']], $data);

            return response()->json($record);
        });
    }

    public function deleteException(Request $request, Organization $organization, Place $place, Resource $resource, int $exception): Response
    {
        return DB::transaction(function () use ($request, $organization, $place, $resource, $exception): Response {
            $this->write($request, $organization, $place, 'resources.manage');
            abort_unless($resource->place_id === $place->id, 404);
            $resource->availabilityExceptions()->findOrFail($exception)->delete();

            return response()->noContent();
        });
    }

    public function package(Request $request, Organization $organization, Place $place, Package $package): JsonResponse
    {
        $this->access->authorize($request->user(), $organization, 'packages.view', $place);
        abort_unless($package->place_id === $place->id, 404);

        return response()->json($package);
    }

    public function packageResources(Request $request, Organization $organization, Place $place, Package $package): LengthAwarePaginator
    {
        $this->access->authorize($request->user(), $organization, 'packages.view', $place);
        abort_unless($package->place_id === $place->id, 404);
        $page = $this->access->pagination($request);

        return $package->resources()->orderBy('resources.id')->paginate($page['per_page'])->withQueryString();
    }

    public function savePackage(Request $request, Organization $organization, Place $place, ?Package $package = null): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $place, $package): JsonResponse {
            $this->write($request, $organization, $place, 'packages.manage');
            abort_unless(in_array($place->booking_type, ['packages', 'both'], true), 422);
            abort_if($package && $package->place_id !== $place->id, 404);
            $data = $request->validate([
                'name' => 'required|string|max:255', 'description' => 'nullable|string|max:10000',
                'benefit_type' => ['required', Rule::in(['period_access', 'session_credits'])],
                'price_riyal' => ['required', 'integer', 'min:0', 'regex:/^\d+$/D'],
                'validity_days' => 'required|integer|min:1|max:36500',
                'session_count' => 'required_if:benefit_type,session_credits|nullable|integer|min:1|max:100000',
                'session_duration_minutes' => 'required_if:benefit_type,session_credits|nullable|integer|min:1|max:1440',
                'is_active' => 'required|boolean', 'resource_ids' => 'sometimes|array|max:100',
                'resource_ids.*' => ['integer', 'distinct', Rule::exists('resources', 'id')->where('place_id', $place->id)->whereNull('deleted_at')],
                'place_id' => 'prohibited',
            ]);
            $resources = $data['resource_ids'] ?? [];
            unset($data['resource_ids']);
            if ($data['benefit_type'] === 'period_access') {
                $data['session_count'] = $data['session_duration_minutes'] = null;
                $resources = [];
            }
            $creating = $package === null;
            $package ??= $place->packages()->make();
            $package->fill($data)->save();
            $package->resources()->sync($resources);

            return response()->json($package->fresh(), $creating ? 201 : 200);
        });
    }

    public function saveHours(Request $request, Organization $organization, Place $place, ?int $hour = null): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $place, $hour): JsonResponse {
            $this->write($request, $organization, $place, 'places.manage');
            $data = $request->validate(['weekday' => 'required|integer|between:0,6', 'opens_at' => 'required|date_format:H:i', 'closes_at' => 'required|date_format:H:i|after:opens_at']);
            $record = $hour ? $place->openingHours()->findOrFail($hour) : $place->openingHours()->make();
            $overlap = $place->openingHours()->when($hour, fn ($q) => $q->whereKeyNot($hour))->where('weekday', $data['weekday'])->where('opens_at', '<', $data['closes_at'])->where('closes_at', '>', $data['opens_at'])->exists();
            if ($overlap) {
                throw ValidationException::withMessages(['opens_at' => 'Opening intervals must not overlap.']);
            }
            $record->fill($data)->save();

            return response()->json($record, $hour ? 200 : 201);
        });
    }

    public function deleteHours(Request $request, Organization $organization, Place $place, int $hour): Response
    {
        return DB::transaction(function () use ($request, $organization, $place, $hour): Response {
            $this->write($request, $organization, $place, 'places.manage');
            $place->openingHours()->findOrFail($hour)->delete();

            return response()->noContent();
        });
    }

    public function saveImage(Request $request, Organization $organization, Place $place, ?int $image = null): JsonResponse
    {
        $path = null;
        try {
            return DB::transaction(function () use ($request, $organization, $place, $image, &$path): JsonResponse {
                $this->write($request, $organization, $place, 'places.manage');
                $record = $image ? $place->images()->findOrFail($image) : $place->images()->make();
                $data = $request->validate(['file' => [$image ? 'sometimes' : 'required', 'image', 'mimes:jpeg,png,webp', 'max:10240'], 'alt_text' => 'nullable|string|max:255', 'is_cover' => 'sometimes|boolean', 'path' => 'prohibited']);
                unset($data['file']);
                $oldPath = $record->path;
                if ($request->hasFile('file')) {
                    $path = $request->file('file')->store('places', 'public');
                    $data['path'] = $path;
                }
                if (! $image) {
                    $data['sort_order'] = ($place->images()->max('sort_order') ?? 0) + 1;
                }
                if ($data['is_cover'] ?? false) {
                    $place->images()->whereKeyNot($record->id ?? 0)->update(['is_cover' => false]);
                }
                $record->fill($data)->save();
                if ($path && $oldPath) {
                    DB::afterCommit(fn () => rescue(fn () => $this->deleteUnusedImage($oldPath), report: true));
                }

                return response()->json($record, $image ? 200 : 201);
            });
        } catch (\Throwable $exception) {
            if ($path) {
                Storage::disk('public')->delete($path);
            }
            throw $exception;
        }
    }

    public function deleteImage(Request $request, Organization $organization, Place $place, int $image): Response
    {
        return DB::transaction(function () use ($request, $organization, $place, $image): Response {
            $this->write($request, $organization, $place, 'places.manage');
            $record = $place->images()->findOrFail($image);
            $path = $record->path;
            $record->delete();
            DB::afterCommit(fn () => rescue(fn () => $this->deleteUnusedImage($path), report: true));

            return response()->noContent();
        });
    }

    public function reorderImages(Request $request, Organization $organization, Place $place): Response
    {
        return DB::transaction(function () use ($request, $organization, $place): Response {
            $this->write($request, $organization, $place, 'places.manage');
            $data = $request->validate(['images' => 'required|array|min:1|max:100', 'images.*.id' => ['required', 'integer', 'distinct', Rule::exists('place_images', 'id')->where('place_id', $place->id)], 'images.*.sort_order' => 'required|integer|min:0|max:1000000']);
            foreach ($data['images'] as $image) {
                $place->images()->whereKey($image['id'])->update(['sort_order' => $image['sort_order']]);
            }

            return response()->noContent();
        });
    }

    public function moveImage(Request $request, Organization $organization, Place $place, int $image): Response
    {
        return DB::transaction(function () use ($request, $organization, $place, $image): Response {
            $this->write($request, $organization, $place, 'places.manage');
            $data = $request->validate(['direction' => 'required|in:up,down']);
            $place->images()->findOrFail($image);
            DB::statement('UPDATE place_images AS image SET sort_order = ordered.position * 10 FROM (SELECT id, row_number() OVER (ORDER BY sort_order, id) AS position FROM place_images WHERE place_id = ?) AS ordered WHERE image.id = ordered.id', [$place->id]);
            $record = $place->images()->findOrFail($image);
            $up = $data['direction'] === 'up';
            $neighbor = $place->images()->where('sort_order', $up ? '<' : '>', $record->sort_order)->orderBy('sort_order', $up ? 'desc' : 'asc')->first();
            if ($neighbor) {
                $order = $record->sort_order;
                $record->update(['sort_order' => $neighbor->sort_order]);
                $neighbor->update(['sort_order' => $order]);
            }

            return response()->noContent();
        });
    }

    public function moderateReview(Request $request, Organization $organization, Place $place, int $review): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $place, $review): JsonResponse {
            $this->write($request, $organization, $place, 'reviews.manage');
            $record = $place->reviews()->findOrFail($review);
            $data = $request->validate(['status' => ['required', Rule::in(['published', 'hidden'])]]);
            $record->update($data);

            return response()->json($record);
        });
    }

    private function write(Request $request, Organization $organization, Place $place, string $permission): void
    {
        $this->access->lock($organization);
        $this->access->authorize($request->user(), $organization, $permission, $place);
        Place::whereKey($place->id)->lockForUpdate()->firstOrFail();
    }

    private function deleteUnusedImage(string $path): void
    {
        if (str_starts_with($path, 'places/') && ! PlaceImage::where('path', $path)->exists()) {
            Storage::disk('public')->delete($path);
        }
    }
}
