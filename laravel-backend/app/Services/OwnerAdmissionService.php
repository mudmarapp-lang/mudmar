<?php

namespace App\Services;

use App\Models\AccessPass;
use App\Models\Booking;
use App\Models\CheckIn;
use App\Models\Organization;
use App\Models\PackageUsage;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class OwnerAdmissionService
{
    public function __construct(private OwnerScopeService $scope, private OwnerOperationsService $operations, private BookingAccessService $passes) {}

    public function resolve(User $actor, string $code, int $place): Booking
    {
        $this->scope->authorize($actor, $place, 'checkins.manage');
        $booking = Booking::whereIn('place_id', $this->scope->places($actor, 'checkins.manage')->select('places.id'))
            ->where(function ($q) use ($code): void {
                $q->where(fn ($reference) => Str::isUuid($code) ? $reference->where('reference', $code) : $reference->whereRaw('FALSE'))->orWhereHas('accessPasses', fn ($p) => $p->where('token_hash', hash('sha256', $code)))
                    ->orWhereHas('packageBooking.customerPackage.accessPasses', fn ($p) => $p->where('token_hash', hash('sha256', $code)));
            })->firstOrFail();
        abort_unless($booking->place_id === $place, 422, 'This booking belongs to a different place.');

        return $booking;
    }

    public function admissionKey(Booking $booking, ?string $operation = null): string
    {
        if ($booking->type === 'slot') {
            return 'slot:'.$booking->id;
        }
        if ($booking->packageBooking->benefit_type_snapshot === 'session_credits') {
            return 'session:'.$booking->id.':'.$operation;
        }

        return 'package:'.$booking->id.':'.now('Asia/Riyadh')->toDateString();
    }

    public function blocked(Booking $booking): ?string
    {
        if ($booking->status !== 'confirmed') {
            return 'not_confirmed';
        }
        if (! $booking->user->is_active || ! $booking->place->organization->is_active || $booking->place->status !== 'published') {
            return 'inactive';
        }
        $membership = $booking->packageBooking?->customerPackage;
        if ($booking->type === 'package' && ($membership === null || ($membership->remaining_sessions !== null && $membership->remaining_sessions <= 0))) {
            return 'exhausted';
        }
        if ($booking->type === 'slot' || $booking->packageBooking->benefit_type_snapshot === 'period_access') {
            $admissions = CheckIn::where(function ($query) use ($booking): void {
                $query->where('admission_key', $this->admissionKey($booking))->orWhereHas('accessPass', function ($pass) use ($booking): void {
                    $pass->where('booking_id', $booking->id)->orWhereHas('customerPackage.packageBooking', fn ($package) => $package->where('booking_id', $booking->id));
                });
            });
            if ($booking->type === 'package') {
                $admissions->where('checked_in_at', '>=', now('Asia/Riyadh')->startOfDay())->where('checked_in_at', '<', now('Asia/Riyadh')->addDay()->startOfDay());
            }
            if ($admissions->exists()) {
                return 'already_checked_in';
            }
        }
        if ($this->operations->paid($booking->id) < $booking->total_riyal) {
            return 'unpaid';
        }
        if (! $this->passes->eligible($booking)) {
            return 'expired_or_revoked';
        }
        $start = $booking->type === 'slot' ? $booking->slotBooking->starts_at : $membership->activated_at;
        $end = $booking->type === 'slot' ? $booking->slotBooking->ends_at : $membership->expires_at;
        if ($start->isFuture()) {
            return 'not_started';
        }
        if (! $end->isFuture()) {
            return 'expired';
        }

        return null;
    }

    public function confirm(User $actor, string $code, int $place, string $key): CheckIn
    {
        return DB::transaction(function () use ($actor, $code, $place, $key): CheckIn {
            $selected = $this->scope->authorize($actor, $place, 'checkins.manage');
            Organization::whereKey($selected->organization_id)->lockForUpdate()->firstOrFail();
            $booking = $this->resolve($actor, $code, $place);
            $booking = Booking::lockForUpdate()->findOrFail($booking->id);
            $membership = $booking->packageBooking?->customerPackage()->lockForUpdate()->first();
            if ($booking->packageBooking) {
                $booking->packageBooking->setRelation('customerPackage', $membership);
            }
            $existing = CheckIn::where('idempotency_key', $key)->first();
            if ($existing) {
                $existingBooking = $existing->accessPass->booking_id ?? $existing->accessPass->customerPackage?->packageBooking?->booking_id;
                abort_unless($existing->verified_by === $actor->id && $existingBooking === $booking->id, 409);

                return $existing;
            }
            $reason = $this->blocked($booking);
            abort_if($reason !== null, 409, $reason ?? 'Check-in unavailable.');
            $issued = $this->passes->issue($booking);
            $pass = AccessPass::where('token_hash', hash('sha256', $issued['code']))->lockForUpdate()->firstOrFail();
            abort_unless($this->passes->valid($pass), 409, 'Access pass is no longer valid.');
            $checkIn = $pass->checkIns()->create(['verified_by' => $actor->id, 'checked_in_at' => now(), 'idempotency_key' => $key, 'admission_key' => $this->admissionKey($booking, $key)]);
            if ($membership && $membership->remaining_sessions !== null) {
                $membership->decrement('remaining_sessions');
                PackageUsage::create(['customer_package_id' => $membership->id, 'check_in_id' => $checkIn->id, 'sessions_used' => 1, 'used_at' => now()]);
            }

            return $checkIn;
        });
    }
}
