<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Services\BookingService;
use Illuminate\Http\Request;

class BookingController extends Controller
{
    public function index(Request $request)
    {
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:50', 'status' => 'sometimes|in:all,active,pending,expired']);

        $query = $request->user()->bookings()->with(['slotBooking.resource', 'packageBooking.customerPackage', 'place.coverImage', 'place.category']);
        $status = $data['status'] ?? 'all';
        if ($status === 'pending') {
            $query->where('status', 'pending');
        } elseif ($status === 'active') {
            $query->where('status', 'confirmed')->whereHas('packageBooking.customerPackage', fn ($q) => $q->where('status', 'active')->where('activated_at', '<=', now())->where('expires_at', '>', now())->where(fn ($q) => $q->whereNull('remaining_sessions')->orWhere('remaining_sessions', '>', 0)));
        } elseif ($status === 'expired') {
            $query->where(fn ($q) => $q->where('status', 'expired')->orWhereHas('packageBooking.customerPackage', fn ($q) => $q->where('status', 'expired')->orWhere('expires_at', '<=', now())->orWhere('remaining_sessions', '<=', 0)));
        }

        return $query->latest()->orderByDesc('id')->paginate($data['per_page'] ?? 20)->withQueryString();
    }

    public function show(Request $request, Booking $booking)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return $booking->load(['slotBooking.resource', 'packageBooking.customerPackage', 'place.coverImage', 'place.category']);
    }

    public function store(Request $request, BookingService $service)
    {
        $data = $request->validate(['type' => 'required|in:slot,package', 'resource_id' => 'required_if:type,slot|integer', 'starts_at' => 'required_if:type,slot|date', 'duration_minutes' => 'required_if:type,slot|integer|min:1|max:1440', 'package_id' => 'required_if:type,package|integer', 'idempotency_key' => 'required|string|min:8|max:100', 'notes' => 'nullable|string|max:2000', 'confirmation_method' => 'sometimes|in:whatsapp,pay_on_arrival']);
        $booking = $data['type'] === 'slot' ? $service->reserveSlot($request->user(), (int) $data['resource_id'], $data['starts_at'], (int) $data['duration_minutes'], $data['idempotency_key'], $data['notes'] ?? null) : $service->purchasePackage($request->user(), (int) $data['package_id'], $data['idempotency_key'], $data['notes'] ?? null, $data['confirmation_method'] ?? 'pay_on_arrival');

        return response()->json($booking, 201);
    }

    public function confirm(Request $request, Booking $booking, BookingService $service)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return $service->confirm($booking, $request->user());
    }

    public function access(Request $request, Booking $booking): array
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return \Illuminate\Support\Facades\DB::transaction(function () use ($booking) {
            $booking = Booking::query()->lockForUpdate()->findOrFail($booking->id);
            $membership = $booking->packageBooking?->customerPackage()->lockForUpdate()->first();
            abort_unless($booking->status === 'confirmed' && $membership && $membership->status === 'active' && $membership->activated_at->lessThanOrEqualTo(now()) && $membership->expires_at->isFuture() && ($membership->remaining_sessions === null || $membership->remaining_sessions > 0), 422, 'Membership is not active.');
            $code = 'MD-'.strtoupper(substr(hash_hmac('sha256', 'membership:'.$membership->id, config('app.key')), 0, 12));
            $pass = $membership->accessPasses()->firstOrCreate(['token_hash' => hash('sha256', $code)], ['valid_from' => $membership->activated_at, 'valid_until' => $membership->expires_at]);
            abort_if($pass->revoked_at || $pass->valid_from->isFuture() || ! $pass->valid_until->isFuture(), 422, 'Access pass is not valid.');

            return ['code' => $code, 'valid_from' => $pass->valid_from, 'valid_until' => $pass->valid_until];
        });
    }

    public function cancel(Request $request, Booking $booking, BookingService $service)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return $service->cancel($booking, $request->user());
    }
}
