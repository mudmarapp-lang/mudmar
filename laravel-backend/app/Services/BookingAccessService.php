<?php

namespace App\Services;

use App\Models\AccessPass;
use App\Models\Booking;
use Illuminate\Support\Facades\DB;

class BookingAccessService
{
    public function eligible(Booking $booking): bool
    {
        if ($booking->status !== 'confirmed') {
            return false;
        }
        if ($booking->type === 'slot') {
            return $booking->slotBooking !== null && $booking->slotBooking->ends_at->isFuture()
                && ! $booking->accessPasses()->whereNotNull('revoked_at')->exists();
        }
        $membership = $booking->packageBooking?->customerPackage;

        return $membership !== null && $membership->status === 'active'
            && $membership->activated_at->lessThanOrEqualTo(now()) && $membership->expires_at->isFuture()
            && ($membership->remaining_sessions === null || $membership->remaining_sessions > 0)
            && ! $membership->accessPasses()->whereNotNull('revoked_at')->exists();
    }

    public function code(Booking $booking): string
    {
        $subject = $booking->type === 'slot' ? 'booking:'.$booking->id : 'membership:'.$booking->packageBooking->customerPackage->id;

        return 'MD-'.strtoupper(substr(hash_hmac('sha256', $subject, config('app.key')), 0, 12));
    }

    /** @return array{code: string, valid_from: mixed, valid_until: mixed} */
    public function issue(Booking $booking): array
    {
        return DB::transaction(function () use ($booking) {
            $booking = Booking::query()->lockForUpdate()->findOrFail($booking->id);
            $membership = $booking->packageBooking?->customerPackage()->lockForUpdate()->first();
            if ($booking->packageBooking) {
                $booking->packageBooking->setRelation('customerPackage', $membership);
            }
            abort_unless($this->eligible($booking), 422, 'Booking is not eligible for an access pass.');
            $code = $this->code($booking);
            $relation = $booking->type === 'slot' ? $booking->accessPasses() : $membership->accessPasses();
            $from = $booking->type === 'slot' ? $booking->slotBooking->starts_at : $membership->activated_at;
            $until = $booking->type === 'slot' ? $booking->slotBooking->ends_at : $membership->expires_at;
            $pass = $relation->firstOrCreate(['token_hash' => hash('sha256', $code)], ['valid_from' => $from, 'valid_until' => $until]);
            abort_if($pass->revoked_at !== null, 422, 'Access pass has been revoked.');
            $pass->update(['valid_from' => $from, 'valid_until' => $until]);

            return ['code' => $code, 'valid_from' => $from, 'valid_until' => $until];
        });
    }

    public function valid(AccessPass $pass): bool
    {
        $pass->refresh();
        $booking = $pass->booking ?? $pass->customerPackage?->packageBooking?->booking;

        $start = $booking?->type === 'slot' ? $booking->slotBooking?->starts_at : $booking?->packageBooking?->customerPackage?->activated_at;
        $end = $booking?->type === 'slot' ? $booking->slotBooking?->ends_at : $booking?->packageBooking?->customerPackage?->expires_at;

        return $booking !== null && $this->eligible($booking) && $pass->revoked_at === null
            && $start !== null && $end !== null && $start->lessThanOrEqualTo(now()) && $end->isFuture()
            && $pass->valid_from->lessThanOrEqualTo(now()) && $pass->valid_until->isFuture();
    }
}
