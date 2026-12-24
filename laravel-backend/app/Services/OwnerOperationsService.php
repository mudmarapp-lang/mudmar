<?php

namespace App\Services;

use App\Jobs\SendVenueNotice;
use App\Models\Booking;
use App\Models\Organization;
use App\Models\OwnerBookingRequest;
use App\Models\Package;
use App\Models\Place;
use App\Models\Resource;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class OwnerOperationsService
{
    public function __construct(private OwnerScopeService $scope, private BookingService $bookings, private AvailabilityService $availability) {}

    public function bookings(Request $request, string $permission = 'bookings.view'): Builder
    {
        return Booking::whereIn('place_id', $this->scope->checked($request, $permission)->select('places.id'));
    }

    public function paid(int $booking): int
    {
        return app(BookingPayments::class)->paid($booking);
    }

    /** @return array<string, mixed> */
    public function summary(Booking $booking, User $actor): array
    {
        $booking->loadMissing(['place.category', 'slotBooking.resource', 'packageBooking.customerPackage', 'user']);
        $financial = $this->scope->places($actor, 'payments.view', place: $booking->place_id)->exists();
        $paid = $financial ? $this->paid($booking->id) : null;

        $lifecycle = app(BookingLifecycle::class);
        $state = $lifecycle->snapshot($booking);
        $view = $this->scope->places($actor, 'bookings.view', place: $booking->place_id)->exists();
        $manage = $view && $this->scope->places($actor, 'bookings.manage', place: $booking->place_id)->exists();
        $collect = $view && $financial && $this->scope->places($actor, 'payments.collect', place: $booking->place_id)->exists()
            && $state['booking_status'] === 'confirmed' && app(BookingPayments::class)->outstanding($booking) > 0
            && $state['payment_status'] !== 'processing' && ! $state['payment_needs_review'];
        $state['allowed_actions'] = array_values(array_filter([
            $manage && $lifecycle->canConfirm($booking) ? 'confirm' : null,
            $manage && $lifecycle->canCancel($booking, true) ? 'cancel' : null,
            $collect ? 'collect_payment' : null,
            $this->scope->places($actor, 'checkins.manage', place: $booking->place_id)->exists() && $state['blocked_reason'] === null ? 'check_in' : null,
        ]));
        if (! $financial) {
            $state['payment_status'] = null;
            $state['payment_needs_review'] = null;
        }

        return array_merge($state, [
            'can_confirm' => in_array('confirm', $state['allowed_actions'], true),
            'can_collect_payment' => $collect,
            'can_check_in' => in_array('check_in', $state['allowed_actions'], true),
            'id' => $booking->id, 'reference' => $booking->reference, 'organization_id' => $booking->place->organization_id,
            'place_id' => $booking->place_id, 'place_name' => $booking->place->name, 'category_name' => $booking->place->category?->name,
            'resource_name' => $booking->slotBooking?->resource?->name, 'package_name' => $booking->packageBooking?->name_snapshot,
            'customer_name' => $booking->user->name, 'customer_phone' => $booking->user->phone,
            'benefit_type' => $booking->packageBooking?->benefit_type_snapshot, 'remaining_sessions' => $booking->packageBooking?->customerPackage?->remaining_sessions,
            'valid_until' => $state['valid_until'],
            'type' => $booking->type, 'status' => $state['booking_status'],
            'starts_at' => $booking->slotBooking?->starts_at?->toIso8601String(), 'ends_at' => $booking->slotBooking?->ends_at?->toIso8601String(),
            'created_at' => $booking->created_at->toIso8601String(),
            'total_riyal' => $financial ? $booking->total_riyal : null, 'collected_riyal' => $paid,
            'outstanding_riyal' => $financial ? max(0, $booking->total_riyal - $paid) : null,
            'payment_state' => $state['payment_status'],
        ]);
    }

    public function day(Builder $query, CarbonImmutable $day): Builder
    {
        $end = $day->addDay();

        return $query->where(fn ($q) => $q->where(fn ($slot) => $slot->where('type', 'slot')->whereHas('slotBooking', fn ($s) => $s->where('starts_at', '>=', $day)->where('starts_at', '<', $end)))
            ->orWhere(fn ($package) => $package->where('type', 'package')->where('created_at', '>=', $day)->where('created_at', '<', $end)));
    }

    /** @return array<string, mixed> */
    public function dashboard(Request $request): array
    {
        $data = $request->validate(['date' => 'sometimes|date_format:Y-m-d']);
        $day = CarbonImmutable::parse($data['date'] ?? now()->toDateString(), 'Asia/Riyadh')->startOfDay();
        $visible = $this->bookings($request);
        $daily = $this->day(clone $visible, $day)->where(fn ($q) => $q->where(fn ($q) => app(BookingLifecycle::class)->filterStatus($q, 'confirmed'))
            ->orWhere(fn ($q) => app(BookingLifecycle::class)->filterStatus($q, 'completed')));
        $counts = (clone $daily)->selectRaw("COUNT(*) AS total, COUNT(*) FILTER (WHERE type = 'slot') AS slots, COUNT(*) FILTER (WHERE type = 'package') AS packages")->first();
        $filters = $this->scope->filters($request);
        $financialPlaces = $this->scope->places($request->user(), 'payments.view', $filters['organization_id'] ?? null, $filters['place_id'] ?? null);
        $hasFinancial = (clone $financialPlaces)->exists();
        $netPayments = DB::table('payments')->whereIn('booking_id', (clone $daily)->select('bookings.id'))->whereIn('payments.status', ['paid', 'partially_refunded', 'refunded'])
            ->selectRaw('booking_id, SUM(GREATEST(amount_riyal - COALESCE((SELECT SUM(amount_riyal) FROM refunds WHERE payment_id = payments.id AND status = ?), 0), 0)) AS collected', ['succeeded'])->groupBy('booking_id');
        $money = (clone $daily)->whereIn('bookings.place_id', (clone $financialPlaces)->select('places.id'))
            ->leftJoinSub($netPayments, 'net', 'net.booking_id', '=', 'bookings.id')
            ->selectRaw('COALESCE(SUM(total_riyal),0) AS value, COALESCE(SUM(COALESCE(net.collected,0)),0) AS collected, COALESCE(SUM(GREATEST(total_riyal-COALESCE(net.collected,0),0)),0) AS outstanding')->first();
        $next = (clone $visible)->where('status', 'confirmed')->whereHas('slotBooking', fn ($q) => $q->where('starts_at', '>=', $day->isToday() ? now() : $day)->where('starts_at', '<', $day->addDay()))
            ->orderBy(DB::raw('(SELECT starts_at FROM slot_bookings WHERE booking_id = bookings.id)'))->orderBy('bookings.id')->first();
        $requests = OwnerBookingRequest::whereIn('place_id', $this->scope->places($request->user(), 'bookings.manage', $filters['organization_id'] ?? null, $filters['place_id'] ?? null)->select('places.id'))->where('status', 'pending')->where('expires_at', '>', now())->count();

        return [
            'date' => $day->toDateString(), 'timezone' => 'Asia/Riyadh',
            'bookings' => ['total' => (int) $counts->total, 'slots' => (int) $counts->slots, 'packages' => (int) $counts->packages],
            'financial' => ! $hasFinancial ? null : ['confirmed_value_riyal' => (int) $money->value, 'collected_riyal' => (int) $money->collected, 'outstanding_riyal' => (int) $money->outstanding],
            'financial_scope_is_partial' => (clone $visible)->whereNotIn('place_id', (clone $financialPlaces)->select('places.id'))->exists(),
            'pending_requests' => $requests, 'next_booking' => $next ? $this->summary($next, $request->user()) : null,
            'abilities' => [
                'manual_booking' => $this->scope->places($request->user(), 'bookings.manage', $filters['organization_id'] ?? null, $filters['place_id'] ?? null)->whereIn('places.id', (clone $financialPlaces)->select('places.id'))->exists(),
                'check_in' => $this->scope->places($request->user(), 'checkins.manage', $filters['organization_id'] ?? null, $filters['place_id'] ?? null)->exists(),
                'requests' => $this->scope->places($request->user(), 'bookings.manage', $filters['organization_id'] ?? null, $filters['place_id'] ?? null)->exists(),
            ],
        ];
    }

    /** @param array<string, mixed> $data */
    public function quote(Place $place, array $data): int
    {
        if ($data['type'] === 'slot') {
            $resource = Resource::where('place_id', $place->id)->findOrFail($data['resource_id']);
            $start = CarbonImmutable::parse($data['starts_at'], 'Asia/Riyadh');
            abort_unless($start->lessThanOrEqualTo(now()->addDays(90)), 422);
            $price = $this->availability->quote($resource, $start, (int) $data['duration_minutes']);
            $busy = $resource->slotBookings()->where('blocks_availability', true)->where('starts_at', '<', $start->addMinutes((int) $data['duration_minutes']))->where('ends_at', '>', $start)
                ->whereHas('booking', fn ($q) => $q->where('status', '!=', 'pending')->orWhereHas('slotBooking', fn ($s) => $s->where('hold_expires_at', '>', now())))->exists();
            abort_if($busy, 409, 'This time is no longer available.');

            return $price;
        }
        $package = Package::where('place_id', $place->id)->findOrFail($data['package_id']);
        abort_unless($package->is_active && $place->status === 'published' && $place->organization->is_active && in_array($place->booking_type, ['packages', 'both'], true), 422);

        return $package->price_riyal;
    }

    /** @param array<string, mixed> $data */
    public function create(Place $place, User $customer, User $actor, array $data, string $key): Booking
    {
        abort_unless($customer->is_active, 422, 'Customer account is inactive.');
        $booking = $data['type'] === 'slot'
            ? $this->bookings->reserveSlot($customer, $data['resource_id'], $data['starts_at'], $data['duration_minutes'], $key, $data['notes'] ?? null)
            : $this->bookings->purchasePackage($customer, $data['package_id'], $key, $data['notes'] ?? null);
        $booking = $this->bookings->confirmForOwner($booking, $actor);
        $booking->update(['created_by_id' => $actor->id]);

        return $booking;
    }

    /** @param array<string, mixed> $data */
    public function manual(User $actor, Place $place, array $data): Booking
    {
        return DB::transaction(function () use ($actor, $place, $data): Booking {
            User::whereKey($actor->id)->lockForUpdate()->firstOrFail();
            Organization::whereKey($place->organization_id)->lockForUpdate()->firstOrFail();
            $this->scope->authorize($actor, $place->id, 'bookings.manage');
            $this->scope->authorize($actor, $place->id, 'payments.view');
            $hash = hash('sha256', json_encode($data));
            $command = DB::table('owner_booking_commands')->where('actor_id', $actor->id)->where('idempotency_key', $data['idempotency_key'])->first();
            if ($command) {
                abort_unless(hash_equals($command->payload_hash, $hash), 409);
                $booking = Booking::findOrFail($command->booking_id);
                abort_unless($booking->place_id === $place->id, 409);

                return $booking;
            }
            $this->quote($place, $data);
            if (! empty($data['customer_phone'])) {
                $phone = '0'.preg_replace('/^(?:\+966|0)/', '', $data['customer_phone']);
                $customer = User::where('phone', $phone)->orWhere('phone', substr($phone, 1))->orWhere('phone', '+966'.substr($phone, 1))->first()
                    ?? User::firstOrCreate(['phone' => $phone], ['name' => $data['customer_name']]);
            } else {
                $customer = User::firstOrCreate(['email' => Str::lower($data['customer_email'])], ['name' => $data['customer_name'], 'password' => Str::random(64)]);
            }
            $booking = $this->create($place, $customer, $actor, $data, 'owner-'.$actor->id.'-'.$data['idempotency_key']);
            abort_unless($booking->total_riyal === (int) $data['expected_price_riyal'], 409, 'The price changed. Review the quote again.');
            DB::table('owner_booking_commands')->insert(['actor_id' => $actor->id, 'idempotency_key' => $data['idempotency_key'], 'payload_hash' => $hash, 'booking_id' => $booking->id, 'created_at' => now(), 'updated_at' => now()]);

            return $booking;
        });
    }

    /** @param array<string, mixed> $data */
    public function requestBooking(User $customer, Place $place, array $data): OwnerBookingRequest
    {
        return DB::transaction(function () use ($customer, $place, $data): OwnerBookingRequest {
            User::whereKey($customer->id)->lockForUpdate()->firstOrFail();
            $hash = hash('sha256', json_encode(['place_id' => $place->id] + $data));
            $existing = OwnerBookingRequest::where('user_id', $customer->id)->where('idempotency_key', $data['idempotency_key'])->first();
            if ($existing) {
                abort_unless(hash_equals($existing->payload_hash, $hash), 409);

                return $existing;
            }
            $price = $this->quote($place, $data);
            $expires = now()->addDay();
            if ($data['type'] === 'slot') {
                $expires = $expires->min(CarbonImmutable::parse($data['starts_at'], 'Asia/Riyadh'));
            }

            $entry = OwnerBookingRequest::create([
                'user_id' => $customer->id, 'place_id' => $place->id, 'type' => $data['type'],
                'resource_id' => $data['resource_id'] ?? null, 'package_id' => $data['package_id'] ?? null,
                'starts_at' => $data['starts_at'] ?? null, 'duration_minutes' => $data['duration_minutes'] ?? null,
                'quoted_price_riyal' => $price, 'notes' => $data['notes'] ?? null, 'expires_at' => $expires,
                'idempotency_key' => $data['idempotency_key'], 'payload_hash' => $hash,
            ]);
            DB::afterCommit(fn () => rescue(fn () => Bus::dispatch(new SendVenueNotice($entry->id, true))));

            return $entry;
        });
    }

    public function decide(User $actor, OwnerBookingRequest $entry, bool $accept, ?string $reason): OwnerBookingRequest
    {
        return DB::transaction(function () use ($actor, $entry, $accept, $reason): OwnerBookingRequest {
            Organization::whereKey($entry->place->organization_id)->lockForUpdate()->firstOrFail();
            $entry = OwnerBookingRequest::lockForUpdate()->findOrFail($entry->id);
            $place = $this->scope->authorize($actor, $entry->place_id, 'bookings.manage');
            $target = $accept ? 'accepted' : 'rejected';
            if ($entry->status === $target) {
                abort_unless($accept || $entry->rejection_reason === $reason, 409);

                return $entry;
            }
            abort_unless($entry->status === 'pending', 409, 'This request has already been decided.');
            abort_unless($entry->expires_at->isFuture(), 410, 'This request has expired.');
            $booking = null;
            if ($accept) {
                $data = ['type' => $entry->type, 'resource_id' => $entry->resource_id, 'package_id' => $entry->package_id, 'starts_at' => $entry->starts_at?->toIso8601String(), 'duration_minutes' => $entry->duration_minutes, 'notes' => $entry->notes];
                abort_unless($this->quote($place, $data) === $entry->quoted_price_riyal, 409, 'Price changed. Ask the customer to submit a new request.');
                $booking = $this->create($place, $entry->user, $actor, $data, 'owner-request-'.$entry->id);
                abort_unless($booking->total_riyal === $entry->quoted_price_riyal, 409);
            }
            $entry->update(['status' => $target, 'booking_id' => $booking?->id, 'decided_by' => $actor->id, 'decided_at' => now(), 'rejection_reason' => $reason]);

            return $entry->fresh();
        });
    }
}
