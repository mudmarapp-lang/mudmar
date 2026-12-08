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
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:50']);

        return $request->user()->bookings()->with(['slotBooking.resource', 'packageBooking', 'place'])->latest()->orderByDesc('id')->paginate($data['per_page'] ?? 20)->withQueryString();
    }

    public function show(Request $request, Booking $booking)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return $booking->load(['slotBooking.resource', 'packageBooking', 'payments', 'statusHistory']);
    }

    public function store(Request $request, BookingService $service)
    {
        $data = $request->validate(['type' => 'required|in:slot,package', 'resource_id' => 'required_if:type,slot|integer', 'starts_at' => 'required_if:type,slot|date', 'duration_minutes' => 'required_if:type,slot|integer|min:1|max:1440', 'package_id' => 'required_if:type,package|integer', 'idempotency_key' => 'required|string|min:8|max:100', 'notes' => 'nullable|string|max:2000']);
        $booking = $data['type'] === 'slot' ? $service->reserveSlot($request->user(), (int) $data['resource_id'], $data['starts_at'], (int) $data['duration_minutes'], $data['idempotency_key'], $data['notes'] ?? null) : $service->purchasePackage($request->user(), (int) $data['package_id'], $data['idempotency_key'], $data['notes'] ?? null);

        return response()->json($booking, 201);
    }

    public function confirm(Request $request, Booking $booking, BookingService $service)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return $service->confirm($booking, $request->user());
    }

    public function cancel(Request $request, Booking $booking, BookingService $service)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return $service->cancel($booking, $request->user());
    }
}
