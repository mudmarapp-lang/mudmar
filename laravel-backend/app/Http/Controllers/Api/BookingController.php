<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\SlotBooking;
use App\Services\BookingAccessService;
use App\Services\BookingLifecycle;
use App\Services\BookingService;
use App\Services\PaymentService;
use Illuminate\Http\Request;

class BookingController extends Controller
{
    public function index(Request $request)
    {
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:50', 'status' => 'sometimes|in:all,active,pending,expired,upcoming,repeat,confirmed,completed,cancelled']);

        $query = $request->user()->bookings()->getQuery()->with(['slotBooking.resource', 'packageBooking.customerPackage', 'place.coverImage', 'place.category']);
        $status = $data['status'] ?? 'all';
        if ($status === 'upcoming') {
            $query->where('status', 'confirmed')->whereHas('slotBooking', fn ($q) => $q->where('starts_at', '>', now()))
                ->orderBy(SlotBooking::select('starts_at')->whereColumn('booking_id', 'bookings.id')->limit(1));
        } elseif ($status === 'repeat') {
            $query->with(['packageBooking.package' => fn ($q) => $q->where('is_active', true)])->whereIn('status', ['confirmed', 'completed'])->whereHas('place', fn ($q) => $q->where('status', 'published'));
        } elseif (in_array($status, ['pending', 'confirmed', 'completed', 'cancelled'], true)) {
            app(BookingLifecycle::class)->filterStatus($query, $status);
        } elseif ($status === 'active') {
            $now = now();
            $query->where('status', 'confirmed')->where(function ($active) use ($now) {
                $active->whereHas('slotBooking', fn ($slot) => $slot->where('ends_at', '>', $now))
                    ->orWhereHas('packageBooking.customerPackage', fn ($membership) => $membership
                        ->where('status', 'active')
                        ->where('activated_at', '<=', $now)
                        ->where('expires_at', '>', $now)
                        ->where(fn ($sessions) => $sessions->whereNull('remaining_sessions')->orWhere('remaining_sessions', '>', 0)));
            });
        } elseif ($status === 'expired') {
            app(BookingLifecycle::class)->filterStatus($query, 'expired');
        }

        return $query->latest()->orderByDesc('id')->paginate($data['per_page'] ?? 20)->withQueryString()->through(fn ($booking) => (new BookingResource($booking))->resolve($request));
    }

    public function show(Request $request, Booking $booking)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return (new BookingResource($booking->load(['slotBooking.resource', 'packageBooking.customerPackage', 'place.coverImage', 'place.category'])))->resolve($request);
    }

    public function store(Request $request, BookingService $service)
    {
        $data = $request->validate(['type' => 'required|in:slot,package', 'resource_id' => 'required_if:type,slot|integer', 'starts_at' => 'required_if:type,slot|date', 'duration_minutes' => 'required_if:type,slot|integer|min:1|max:1440', 'package_id' => 'required_if:type,package|integer', 'idempotency_key' => 'required|string|min:8|max:100', 'notes' => 'nullable|string|max:2000', 'expected_price_riyal' => 'sometimes|integer|min:0', 'confirmation_method' => 'sometimes|in:whatsapp,pay_on_arrival,online', 'payment_method' => 'sometimes|in:pay_on_arrival,online', 'contact_channel' => 'nullable|in:whatsapp']);
        $method = $data['payment_method'] ?? $data['confirmation_method'] ?? 'pay_on_arrival';
        $contact = $data['contact_channel'] ?? (($data['confirmation_method'] ?? null) === 'whatsapp' ? 'whatsapp' : null);
        if ($method === 'pay_on_arrival' && $contact === 'whatsapp') {
            $method = 'whatsapp';
        }
        if ($method === 'online') {
            abort_unless(app(PaymentService::class)->enabled(), 503);
        }
        $expectedPrice = isset($data['expected_price_riyal']) ? (int) $data['expected_price_riyal'] : null;
        $booking = $data['type'] === 'slot'
            ? $service->reserveSlot(
                $request->user(), (int) $data['resource_id'], $data['starts_at'], (int) $data['duration_minutes'],
                $data['idempotency_key'], $data['notes'] ?? null, $expectedPrice, $method, $contact
            )
            : $service->purchasePackage(
                $request->user(), (int) $data['package_id'], $data['idempotency_key'],
                $data['notes'] ?? null, $method, $expectedPrice, $contact
            );

        return response()->json((new BookingResource($booking))->resolve($request), 201);
    }

    public function confirm(Request $request, Booking $booking, BookingService $service)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return (new BookingResource($service->confirm($booking, $request->user())))->resolve($request);
    }

    public function access(Request $request, Booking $booking): array
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return app(BookingAccessService::class)->issue($booking);
    }

    public function cancel(Request $request, Booking $booking, BookingService $service)
    {
        abort_unless($booking->user_id === $request->user()->id, 403);

        return (new BookingResource($service->cancel($booking, $request->user())))->resolve($request);
    }
}
