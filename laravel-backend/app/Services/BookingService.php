<?php

namespace App\Services;

use App\Jobs\SendBookingPush;
use App\Models\Booking;
use App\Models\CustomerPackage;
use App\Models\Package;
use App\Models\Resource;
use App\Models\SlotBooking;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class BookingService
{
    public function __construct(private AvailabilityService $availability) {}

    public function reserveSlot(User $user, int $resourceId, string $startsAt, int $duration, string $key, ?string $notes = null, ?int $expectedPrice = null, string $method = 'pay_on_arrival'): Booking
    {
        try {
            return DB::transaction(function () use ($user, $resourceId, $startsAt, $duration, $key, $notes, $expectedPrice, $method) {
                User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();
                $resource = Resource::query()->lockForUpdate()->findOrFail($resourceId);
                $start = CarbonImmutable::parse($startsAt, 'Asia/Riyadh')->setTimezone('Asia/Riyadh');
                $existing = $user->bookings()->where('idempotency_key', $key)->first();
                if ($existing) {
                    $slot = $existing->slotBooking;
                    abort_unless($existing->confirmation_method === $method && $slot && $slot->resource_id === $resourceId && $slot->starts_at->equalTo($start) && $slot->ends_at->equalTo($start->addMinutes($duration)), 409, __('Idempotency key was already used for a different request.'));

                    return $existing->load('slotBooking');
                }
                $this->expireHolds($resourceId);
                $price = $this->availability->quote($resource, $start, $duration);
                if ($expectedPrice !== null && $price !== $expectedPrice) {
                    throw ValidationException::withMessages(['expected_price_riyal' => __('The slot price changed. Choose the slot again to review the new price.')]);
                }
                if ($method === 'online') {
                    abort_if($price === 0 || $start->lte(now()->addMinutes(PaymentService::SESSION_MINUTES)), 422);
                }
                $expiresAt = $start->min(now()->addMinutes($method === 'online' ? PaymentService::SESSION_MINUTES : config('mudmar.slot_request_hold_minutes')));
                $booking = $this->newBooking($user, $resource->place, 'slot', $price, $key, $notes);
                $booking->update(['confirmation_method' => $method]);
                $booking->slotBooking()->create(['place_id' => $resource->place_id, 'resource_id' => $resource->id, 'starts_at' => $start, 'ends_at' => $start->addMinutes($duration), 'hold_expires_at' => $expiresAt, 'blocks_availability' => true]);

                return $booking->load('slotBooking');
            });
        } catch (QueryException $e) {
            if ($e->getCode() === '23P01') {
                throw ValidationException::withMessages(['starts_at' => __('This slot has just been reserved. Choose another time.')]);
            }
            if ($e->getCode() === '23505') {
                abort(409, __('This request was already submitted.'));
            }
            throw $e;
        }
    }

    public function purchasePackage(User $user, int $packageId, string $key, ?string $notes = null, string $confirmationMethod = 'pay_on_arrival', ?int $expectedPrice = null): Booking
    {
        return DB::transaction(function () use ($user, $packageId, $key, $notes, $confirmationMethod, $expectedPrice) {
            User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();
            $package = Package::query()->lockForUpdate()->findOrFail($packageId);
            $existing = $user->bookings()->where('idempotency_key', $key)->first();
            if ($existing) {
                abort_unless($existing->packageBooking?->package_id === $packageId && $existing->confirmation_method === $confirmationMethod && $existing->notes === $notes, 409, __('Idempotency key was used for a different request.'));

                return $existing->load('packageBooking');
            }
            abort_unless($package->is_active && $package->place->status === 'published' && $package->place->organization->is_active && in_array($package->place->booking_type, ['packages', 'both'], true), 422, __('Package is unavailable.'));
            abort_if($confirmationMethod === 'online' && $package->price_riyal === 0, 422);
            abort_if($expectedPrice !== null && $expectedPrice !== $package->price_riyal, 422, __('Package price changed.'));
            $booking = $this->newBooking($user, $package->place, 'package', $package->price_riyal, $key, $notes);
            $booking->update(['confirmation_method' => $confirmationMethod]);
            $booking->packageBooking()->create(['place_id' => $package->place_id, 'package_id' => $package->id, 'name_snapshot' => $package->name, 'description_snapshot' => $package->description, 'benefit_type_snapshot' => $package->benefit_type, 'validity_days_snapshot' => $package->validity_days, 'session_count_snapshot' => $package->session_count, 'session_duration_minutes_snapshot' => $package->session_duration_minutes]);

            return $booking->load('packageBooking');
        });
    }

    public function confirm(Booking $booking, User $actor): Booking
    {
        return $this->confirmBooking($booking, $actor, false);
    }

    public function confirmForOwner(Booking $booking, User $actor): Booking
    {
        return $this->confirmBooking($booking, $actor, true);
    }

    private function confirmBooking(Booking $booking, User $actor, bool $owner): Booking
    {
        return DB::transaction(function () use ($booking, $actor, $owner) {
            $booking = Booking::query()->lockForUpdate()->findOrFail($booking->id);
            if ($owner) {
                app(OwnerScopeService::class)->authorize($actor, $booking->place_id, 'bookings.manage');
            } else {
                abort_unless($actor->is_admin && $booking->type === 'package', 403);
            }
            abort_if($booking->confirmation_method === 'online', 422);
            if ($booking->status === 'confirmed') {
                return $booking;
            }
            abort_unless($booking->status === 'pending', 422, __('Only pending bookings can be confirmed.'));
            if ($booking->type === 'slot') {
                $slot = $booking->slotBooking;
                abort_if($slot->hold_expires_at->isPast() || $slot->starts_at->isPast(), 422, __('This reservation has expired.'));
                $this->availability->quote($slot->resource, CarbonImmutable::instance($slot->starts_at), (int) $slot->starts_at->diffInMinutes($slot->ends_at));
            }
            app(PaymentService::class)->ensureNoLateOrder($booking);
            $booking->payments()->firstOrCreate(['provider' => 'pay_on_arrival'], ['status' => 'pending', 'amount_riyal' => $booking->total_riyal, 'currency' => 'SAR', 'idempotency_key' => (string) Str::uuid()]);

            return $this->activate($booking, $actor->id);
        });
    }

    public function confirmPaid(Booking $booking): void
    {
        abort_unless($booking->status === 'pending' && $booking->confirmation_method === 'online' && $booking->payments()->where('status', 'paid')->exists(), 422);
        $this->activate($booking, null);
    }

    private function activate(Booking $booking, ?int $actorId): Booking
    {
        $this->transition($booking, 'confirmed', $actorId);
        if ($booking->type === 'package') {
            $detail = $booking->packageBooking;
            CustomerPackage::firstOrCreate(['package_booking_id' => $detail->id], ['user_id' => $booking->user_id, 'package_id' => $detail->package_id, 'status' => 'active', 'activated_at' => now(), 'expires_at' => now()->addDays($detail->validity_days_snapshot), 'remaining_sessions' => $detail->session_count_snapshot]);
        }

        return $booking->fresh(['slotBooking', 'packageBooking', 'payments']);
    }

    public function cancel(Booking $booking, User $actor): Booking
    {
        return DB::transaction(function () use ($booking, $actor) {
            $booking = Booking::query()->lockForUpdate()->findOrFail($booking->id);
            abort_unless($actor->is_admin || $booking->user_id === $actor->id, 403);
            if ($booking->status === 'cancelled') {
                return $booking;
            }
            abort_unless(in_array($booking->status, ['pending', 'confirmed'], true), 422, __('This booking cannot be cancelled.'));
            if (! $actor->is_admin && $booking->type === 'slot' && $booking->status === 'confirmed') {
                abort_if(now()->greaterThan($booking->slotBooking->starts_at->copy()->subHours($booking->cancellation_notice_hours_snapshot)), 422, __('The cancellation deadline has passed.'));
            }
            // A paid booking needs an explicit refund workflow, not an automatic status edit.
            abort_if($booking->payments()->whereIn('status', ['paid', 'partially_refunded'])->exists(), 422, __('Resolve the payment/refund before cancellation.'));
            if ($booking->type === 'package') {
                $entitlement = $booking->packageBooking->customerPackage;
                abort_if($entitlement && $entitlement->usage()->whereNull('reversed_at')->exists(), 422, __('A used package needs manual review.'));
                $entitlement?->update(['status' => 'cancelled']);
                $entitlement?->accessPasses()->update(['revoked_at' => now()]);
            }
            $booking->update(['cancelled_at' => now()]);
            $this->transition($booking, 'cancelled', $actor->id);
            DB::table('assistant_alerts')->where('booking_id', $booking->id)->delete();
            foreach ($booking->accessPasses as $pass) {
                $pass->update(['revoked_at' => now()]);
            }

            return $booking->fresh();
        });
    }

    public function expireHolds(?int $resourceId = null): int
    {
        $ids = SlotBooking::query()->when($resourceId, fn ($q) => $q->where('resource_id', $resourceId))->where('hold_expires_at', '<=', now())->whereHas('booking', fn ($q) => $q->where('status', 'pending'))->orderBy('id')->lazyById(100);
        $count = 0;
        foreach ($ids as $expiredSlot) {
            $id = $expiredSlot->booking_id;
            DB::transaction(function () use ($id, &$count) {
                $b = Booking::query()->lockForUpdate()->find($id);
                if ($b?->status === 'pending' && $b->slotBooking->hold_expires_at->lessThanOrEqualTo(now())) {
                    $this->transition($b, 'expired', null);
                    $count++;
                }
            });
        }

        return $count;
    }

    private function newBooking(User $user, $place, string $type, int $price, string $key, ?string $notes): Booking
    {
        $b = Booking::create(['reference' => (string) Str::uuid(), 'user_id' => $user->id, 'place_id' => $place->id, 'type' => $type, 'status' => 'pending', 'subtotal_riyal' => $price, 'tax_riyal' => 0, 'total_riyal' => $price, 'currency' => 'SAR', 'cancellation_policy_snapshot' => $place->cancellation_policy, 'cancellation_notice_hours_snapshot' => $place->cancellation_notice_hours, 'idempotency_key' => $key, 'notes' => $notes]);
        $b->statusHistory()->create(['changed_by' => $user->id, 'to_status' => 'pending']);

        return $b;
    }

    private function transition(Booking $booking, string $status, ?int $actor): void
    {
        $from = $booking->status;
        $booking->update(['status' => $status]);
        $booking->statusHistory()->create(['changed_by' => $actor, 'from_status' => $from, 'to_status' => $status]);
        if (in_array($status, ['confirmed', 'cancelled'], true)) {
            SendBookingPush::schedule($booking, $status);
        }
    }
}
