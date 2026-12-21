<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\OwnerBookingRequest;
use App\Models\Place;
use App\Models\Resource;
use App\Services\AvailabilityService;
use App\Services\BookingLifecycle;
use App\Services\BookingPayments;
use App\Services\BookingService;
use App\Services\OwnerAdmissionService;
use App\Services\OwnerOperationsService;
use App\Services\OwnerScopeService;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class OperationsController extends Controller
{
    public function __construct(private OwnerScopeService $scope, private OwnerOperationsService $operations, private OwnerAdmissionService $admission) {}

    public function dashboard(Request $request): JsonResponse
    {
        return response()->json($this->operations->dashboard($request));
    }

    public function places(Request $request): LengthAwarePaginator
    {
        $data = $request->validate(['permission' => 'required|in:bookings.view,bookings.manage,checkins.manage', 'search' => 'sometimes|string|max:100']);
        $query = $this->scope->checked($request, $data['permission']);
        if ($data['permission'] === 'bookings.manage') {
            $query->whereIn('places.id', $this->scope->places($request->user(), 'payments.view')->select('places.id'));
        }

        return $query->when($data['search'] ?? null, fn ($q, $search) => $q->where('name', 'ilike', '%'.$search.'%'))->orderBy('places.name')->orderBy('places.id')
            ->paginate($this->page($request), ['places.id', 'organization_id', 'name', 'city', 'status', 'booking_type', 'avg_rating', 'total_reviews'])->withQueryString();
    }

    public function bookings(Request $request): LengthAwarePaginator
    {
        $data = $request->validate(['date' => 'sometimes|date_format:Y-m-d', 'status' => 'sometimes|in:pending,confirmed,completed,cancelled,expired', 'type' => 'sometimes|in:slot,package', 'search' => 'sometimes|string|max:100']);
        $query = $this->operations->bookings($request)->when($data['status'] ?? null, fn ($q, $status) => app(BookingLifecycle::class)->filterStatus($q, $status))
            ->when($data['type'] ?? null, fn ($q, $type) => $q->where('type', $type))
            ->when($data['search'] ?? null, fn ($q, $search) => $q->whereRaw('reference::text ILIKE ?', ['%'.$search.'%']));
        if (isset($data['date'])) {
            $this->operations->day($query, CarbonImmutable::parse($data['date'], 'Asia/Riyadh')->startOfDay());
        }

        return $query->with(['place.category', 'slotBooking.resource', 'packageBooking.customerPackage', 'user'])->orderByDesc('bookings.created_at')->orderByDesc('bookings.id')->paginate($this->page($request))->withQueryString()
            ->through(fn ($booking) => $this->operations->summary($booking, $request->user()));
    }

    public function booking(Request $request, Booking $booking): JsonResponse
    {
        $this->scope->authorize($request->user(), $booking->place_id, 'bookings.view');
        $result = $this->operations->summary($booking, $request->user());
        $result['created_by'] = $booking->created_by_id ? DB::table('users')->where('id', $booking->created_by_id)->value('name') : null;
        $result['notes'] = $booking->notes;
        $result['remaining_sessions'] = $booking->packageBooking?->customerPackage?->remaining_sessions;

        return response()->json($result);
    }

    public function confirmBooking(Request $request, Booking $booking, BookingService $bookings): JsonResponse
    {
        $this->scope->authorize($request->user(), $booking->place_id, 'bookings.view');
        abort_unless(in_array($booking->type, ['slot', 'package'], true), 404);

        return $this->booking($request, $bookings->confirmForOwner($booking, $request->user()));
    }

    public function collectPayment(Request $request, Booking $booking, BookingPayments $payments): JsonResponse
    {
        $this->scope->authorize($request->user(), $booking->place_id, 'bookings.view');
        $data = $request->validate(['idempotency_key' => 'required|uuid', 'amount_riyal' => 'required|integer|min:1']);
        $payments->collect($booking, $request->user(), $data['idempotency_key'], (int) $data['amount_riyal']);

        return $this->booking($request, $booking->fresh());
    }

    public function cancelBooking(Request $request, Booking $booking, BookingService $bookings): JsonResponse
    {
        $this->scope->authorize($request->user(), $booking->place_id, 'bookings.view');
        $this->scope->authorize($request->user(), $booking->place_id, 'bookings.manage');

        return $this->booking($request, $bookings->cancelForOwner($booking, $request->user()));
    }

    public function history(Request $request, Booking $booking, string $collection): LengthAwarePaginator
    {
        $this->scope->authorize($request->user(), $booking->place_id, $collection === 'payments' ? 'payments.view' : 'bookings.view');
        $relation = $collection === 'payments' ? $booking->payments() : $booking->statusHistory();
        $columns = $collection === 'payments' ? ['id', 'status', 'amount_riyal', 'currency', 'paid_at', 'created_at', 'gateway_mode', 'needs_review'] : ['id', 'from_status', 'to_status', 'reason', 'created_at'];

        $page = $relation->select($columns)->orderByDesc('id')->paginate($this->page($request))->withQueryString();

        return $collection !== 'payments' ? $page : $page->through(function ($payment): array {
            $row = $payment->toArray();
            $row['payment_status'] = $payment->status === 'pending' ? ($payment->gateway_mode ? 'processing' : 'unpaid') : $payment->status;
            unset($row['gateway_mode']);

            return $row;
        });
    }

    public function options(Request $request, Place $place, string $collection): LengthAwarePaginator
    {
        $this->scope->authorize($request->user(), $place->id, 'bookings.manage');
        $this->scope->authorize($request->user(), $place->id, 'payments.view');
        $data = $request->validate(['search' => 'sometimes|string|max:100']);
        $query = $collection === 'resources' ? $place->resources() : $place->packages();

        return $query->where('is_active', true)->when($data['search'] ?? null, fn ($q, $search) => $q->where('name', 'ilike', '%'.$search.'%'))->orderBy('name')->orderBy('id')->paginate($this->page($request))->withQueryString();
    }

    public function quote(Request $request, Place $place): JsonResponse
    {
        $this->scope->authorize($request->user(), $place->id, 'bookings.manage');
        $this->scope->authorize($request->user(), $place->id, 'payments.view');
        $data = $this->bookingInput($request);

        return response()->json(['price_riyal' => $this->operations->quote($place, $data), 'currency' => 'SAR']);
    }

    public function availability(Request $request, Place $place, Resource $resource, AvailabilityService $availability): LengthAwarePaginator
    {
        $this->scope->authorize($request->user(), $place->id, 'bookings.manage');
        $this->scope->authorize($request->user(), $place->id, 'payments.view');
        abort_unless($resource->place_id === $place->id, 404);
        $data = $request->validate(['date' => 'required|date_format:Y-m-d', 'duration_minutes' => 'required|integer|min:1|max:1440']);
        $size = $this->page($request);
        $slots = $availability->slots($resource, $data['date'], (int) $data['duration_minutes']);
        $page = (int) $request->input('page', 1);

        return new LengthAwarePaginator(array_slice($slots, ($page - 1) * $size, $size), count($slots), $size, $page, ['path' => $request->url(), 'query' => $request->query()]);
    }

    public function manual(Request $request, Place $place): JsonResponse
    {
        $this->scope->filters($request);
        $data = $this->bookingInput($request) + $request->validate([
            'customer_email' => 'nullable|required_without:customer_phone|prohibits:customer_phone|email|max:255', 'customer_phone' => ['nullable', 'required_without:customer_email', 'prohibits:customer_email', 'regex:/^(?:0?5[0-9]{8}|\+9665[0-9]{8})$/D'], 'customer_name' => 'required|string|max:255',
            'idempotency_key' => 'required|uuid', 'expected_price_riyal' => 'required|integer|min:0',
        ]);
        $booking = $this->operations->manual($request->user(), $place, $data);

        return response()->json($this->operations->summary($booking, $request->user()), 201);
    }

    public function createRequest(Request $request): JsonResponse
    {
        $extra = $request->validate(['place_id' => 'required|integer|min:1', 'idempotency_key' => 'required|uuid']);
        $place = Place::where('status', 'published')->whereHas('organization', fn ($q) => $q->where('is_active', true))->findOrFail($extra['place_id']);
        $entry = $this->operations->requestBooking($request->user(), $place, $this->bookingInput($request) + ['idempotency_key' => $extra['idempotency_key']]);

        return response()->json(['id' => $entry->id, 'status' => $entry->status, 'expires_at' => $entry->expires_at->toIso8601String(), 'quoted_price_riyal' => $entry->quoted_price_riyal], 201);
    }

    public function requests(Request $request): LengthAwarePaginator
    {
        $data = $request->validate(['status' => 'sometimes|in:pending,accepted,rejected,expired']);
        $status = $data['status'] ?? 'pending';
        $query = OwnerBookingRequest::whereIn('place_id', $this->scope->checked($request, 'bookings.manage')->select('places.id'));
        if ($status === 'expired') {
            $query->where('status', 'pending')->where('expires_at', '<=', now());
        } else {
            $query->where('status', $status)->when($status === 'pending', fn ($q) => $q->where('expires_at', '>', now()));
        }

        return $query->with(['user', 'place', 'resource', 'package'])->orderByDesc('id')->paginate($this->page($request))->withQueryString()->through(fn ($entry) => $this->requestPayload($request, $entry));
    }

    public function requestDetail(Request $request, OwnerBookingRequest $entry): JsonResponse
    {
        $this->scope->authorize($request->user(), $entry->place_id, 'bookings.manage');

        return response()->json($this->requestPayload($request, $entry));
    }

    public function accept(Request $request, OwnerBookingRequest $entry): JsonResponse
    {
        $this->scope->authorize($request->user(), $entry->place_id, 'bookings.manage');

        return response()->json($this->requestPayload($request, $this->operations->decide($request->user(), $entry, true, null)));
    }

    public function reject(Request $request, OwnerBookingRequest $entry): JsonResponse
    {
        $this->scope->authorize($request->user(), $entry->place_id, 'bookings.manage');
        $data = $request->validate(['reason' => 'required|string|min:3|max:1000']);

        return response()->json($this->requestPayload($request, $this->operations->decide($request->user(), $entry, false, $data['reason'])));
    }

    public function resolve(Request $request): JsonResponse
    {
        $this->scope->filters($request);
        $data = $request->validate(['code' => 'required|string|max:200', 'place_id' => 'required|integer|min:1']);
        $booking = $this->admission->resolve($request->user(), $data['code'], (int) $data['place_id']);
        $reason = $this->admission->blocked($booking);

        return response()->json(['booking' => $this->operations->summary($booking, $request->user()), 'eligible' => $reason === null, 'reason' => $reason, 'remaining_after' => $booking->packageBooking?->customerPackage?->remaining_sessions === null ? null : max(0, $booking->packageBooking->customerPackage->remaining_sessions - 1)]);
    }

    public function checkIn(Request $request): JsonResponse
    {
        $this->scope->filters($request);
        $data = $request->validate(['code' => 'required|string|max:200', 'place_id' => 'required|integer|min:1', 'idempotency_key' => 'required|uuid']);
        $entry = $this->admission->confirm($request->user(), $data['code'], (int) $data['place_id'], $data['idempotency_key']);

        return response()->json(['id' => $entry->id, 'checked_in_at' => $entry->checked_in_at->toIso8601String(), 'status' => 'checked_in', 'remaining_sessions' => $entry->accessPass->customerPackage()->value('remaining_sessions')], 201);
    }

    private function page(Request $request): int
    {
        $data = $request->validate(['page' => 'sometimes|integer|min:1|max:1000000', 'per_page' => 'sometimes|integer|min:1|max:100']);

        return (int) ($data['per_page'] ?? 25);
    }

    /** @return array<string, mixed> */
    private function bookingInput(Request $request): array
    {
        return $request->validate([
            'type' => 'required|in:slot,package', 'resource_id' => 'required_if:type,slot|prohibited_if:type,package|integer|min:1',
            'package_id' => 'required_if:type,package|prohibited_if:type,slot|integer|min:1',
            'starts_at' => 'required_if:type,slot|prohibited_if:type,package|date', 'duration_minutes' => 'required_if:type,slot|prohibited_if:type,package|integer|min:1|max:1440',
            'notes' => 'nullable|string|max:2000', 'status' => 'prohibited', 'user_id' => 'prohibited', 'total_riyal' => 'prohibited',
        ]);
    }

    /** @return array<string, mixed> */
    private function requestPayload(Request $request, OwnerBookingRequest $entry): array
    {
        $financial = $this->scope->places($request->user(), 'payments.view', place: $entry->place_id)->exists();

        return ['id' => $entry->id, 'place_id' => $entry->place_id, 'place_name' => $entry->place->name, 'customer_name' => $entry->user->name,
            'customer_phone' => $entry->user->phone, 'resource_name' => $entry->resource?->name, 'package_name' => $entry->package?->name,
            'type' => $entry->type, 'status' => $entry->status === 'pending' && ! $entry->expires_at->isFuture() ? 'expired' : $entry->status,
            'starts_at' => $entry->starts_at?->toIso8601String(), 'duration_minutes' => $entry->duration_minutes,
            'quoted_price_riyal' => $financial ? $entry->quoted_price_riyal : null, 'expires_at' => $entry->expires_at->toIso8601String(),
            'notes' => $entry->notes, 'booking_id' => $entry->booking_id, 'rejection_reason' => $entry->rejection_reason];
    }
}
