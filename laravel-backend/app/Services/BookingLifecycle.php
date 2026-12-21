<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\CheckIn;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Builder;

class BookingLifecycle
{
    public function deadline(Booking $booking): CarbonInterface
    {
        $deadline = $booking->pending_expires_at ?? $booking->slotBooking?->hold_expires_at ?? $booking->created_at->copy()->addMinutes(config('mudmar.booking_request_hold_minutes'));

        return $booking->slotBooking?->hold_expires_at ? $deadline->copy()->min($booking->slotBooking->hold_expires_at) : $deadline;
    }

    public function from(Booking $booking): ?CarbonInterface
    {
        return $booking->slotBooking?->starts_at ?? $booking->packageBooking?->customerPackage?->activated_at;
    }

    public function until(Booking $booking): ?CarbonInterface
    {
        return $booking->slotBooking?->ends_at ?? $booking->packageBooking?->customerPackage?->expires_at;
    }

    public function exhausted(Booking $booking): bool
    {
        return $booking->packageBooking?->customerPackage?->remaining_sessions === 0;
    }

    public function status(Booking $booking): string
    {
        if ($booking->status === 'pending' && $this->deadline($booking)->lte(now())) {
            return 'expired';
        }
        if ($booking->status === 'confirmed') {
            if ($this->exhausted($booking)) {
                return 'completed';
            }
            if ($this->until($booking)?->lte(now()) || $booking->packageBooking?->customerPackage?->status === 'expired') {
                return $this->visits($booking)->exists() ? 'completed' : 'expired';
            }
        }

        return $booking->status;
    }

    public function visits(Booking $booking): Builder
    {
        return CheckIn::whereHas('accessPass', fn ($pass) => $pass->where('booking_id', $booking->id)
            ->orWhereHas('customerPackage.packageBooking', fn ($package) => $package->where('booking_id', $booking->id)));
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

    public function passBlocked(Booking $booking): ?string
    {
        if ($this->exhausted($booking)) {
            return 'exhausted';
        }
        $status = $this->status($booking);
        if ($status !== 'confirmed') {
            return in_array($status, ['expired', 'completed'], true) ? 'expired' : 'not_confirmed';
        }
        if (! $booking->user->is_active || ! $booking->place->organization->is_active || $booking->place->status !== 'published') {
            return 'inactive';
        }
        $membership = $booking->packageBooking?->customerPackage;
        if (! $this->from($booking) || ! $this->until($booking) || ($booking->type === 'package' && $membership?->status !== 'active')) {
            return 'expired_or_revoked';
        }
        if ($booking->accessPasses()->whereNotNull('revoked_at')->exists()
            || ($membership && $membership->accessPasses()->whereNotNull('revoked_at')->exists())) {
            return 'expired_or_revoked';
        }

        return null;
    }

    public function admissionBlocked(Booking $booking): ?string
    {
        if ($reason = $this->passBlocked($booking)) {
            return $reason;
        }
        if ($booking->type === 'slot' || $booking->packageBooking->benefit_type_snapshot === 'period_access') {
            $visits = $this->visits($booking);
            if ($booking->type === 'package') {
                $visits->where('checked_in_at', '>=', now('Asia/Riyadh')->startOfDay())
                    ->where('checked_in_at', '<', now('Asia/Riyadh')->addDay()->startOfDay());
            }
            if ($visits->exists()) {
                return 'already_checked_in';
            }
        }
        if (app(BookingPayments::class)->outstanding($booking) > 0) {
            return 'unpaid';
        }
        if ($this->from($booking)->isFuture()) {
            return 'not_started';
        }

        return null;
    }

    private function ended(Builder $query): void
    {
        $query->where(fn ($q) => $q->whereHas('slotBooking', fn ($slot) => $slot->where('ends_at', '<=', now()))
            ->orWhereHas('packageBooking.customerPackage', fn ($member) => $member->where('expires_at', '<=', now())->orWhere('status', 'expired')));
    }

    private function pendingExpired(Builder $query): void
    {
        $query->where('status', 'pending')->where(fn ($q) => $q
            ->where(fn ($q) => $q->whereNotNull('pending_expires_at')->where('pending_expires_at', '<=', now()))
            ->orWhereHas('slotBooking', fn ($slot) => $slot->where('hold_expires_at', '<=', now()))
            ->orWhere(fn ($q) => $q->whereNull('pending_expires_at')->whereDoesntHave('slotBooking')
                ->where('created_at', '<=', now()->subMinutes(config('mudmar.booking_request_hold_minutes')))));
    }

    public function filterStatus(Builder $query, string $status): Builder
    {
        if ($status === 'pending') {
            return $query->where('status', 'pending')->whereNot(fn ($q) => $this->pendingExpired($q));
        }
        if ($status === 'confirmed') {
            return $query->where('status', 'confirmed')->whereDoesntHave('slotBooking', fn ($s) => $s->where('ends_at', '<=', now()))
                ->whereDoesntHave('packageBooking.customerPackage', fn ($m) => $m->where('expires_at', '<=', now())->orWhere('remaining_sessions', '<=', 0)->orWhere('status', 'expired'));
        }
        if ($status === 'completed') {
            return $query->where(fn ($q) => $q->where('status', 'completed')->orWhere(fn ($q) => $q->where('status', 'confirmed')
                ->where(fn ($q) => $q->whereHas('packageBooking.customerPackage', fn ($m) => $m->where('remaining_sessions', 0))
                    ->orWhere(function ($q) {
                        $this->ended($q);
                        $q->whereHas('accessPasses.checkIns');
                    }))));
        }
        if ($status === 'expired') {
            return $query->where(fn ($q) => $q->where('status', 'expired')
                ->orWhere(fn ($q) => $this->pendingExpired($q))
                ->orWhere(function ($q) {
                    $q->where('status', 'confirmed')->whereDoesntHave('accessPasses.checkIns')
                        ->whereDoesntHave('packageBooking.customerPackage', fn ($m) => $m->where('remaining_sessions', 0));
                    $this->ended($q);
                }));
        }

        return $query->where('status', $status);
    }

    public function due(Builder $query): Builder
    {
        return $query->where(fn ($q) => $q->where(fn ($q) => $this->filterStatus($q, 'expired'))
            ->orWhere(fn ($q) => $this->filterStatus($q, 'completed')))->whereIn('status', ['pending', 'confirmed']);
    }

    public function canConfirm(Booking $booking): bool
    {
        return $this->status($booking) === 'pending' && $booking->confirmation_method !== 'online'
            && ! $booking->payments()->whereNotNull('gateway_mode')->where('status', 'pending')->exists();
    }

    public function canPay(Booking $booking): bool
    {
        return $this->status($booking) === 'pending' && $booking->total_riyal > 0
            && (! $booking->slotBooking || $booking->slotBooking->starts_at->gt(now()->addMinutes(PaymentService::SESSION_MINUTES)))
            && app(BookingPayments::class)->paid($booking->id) === 0
            && ! $booking->payments()->where('needs_review', true)->exists();
    }

    public function canCancel(Booking $booking, bool $staff = false): bool
    {
        if (! in_array($this->status($booking), ['pending', 'confirmed'], true)
            || app(BookingPayments::class)->paid($booking->id) > 0
            || $this->visits($booking)->exists()
            || $booking->packageBooking?->customerPackage?->usage()->whereNull('reversed_at')->exists()) {
            return false;
        }

        return $staff || $booking->status === 'pending' || ! $booking->slotBooking
            || now()->lte($booking->slotBooking->starts_at->copy()->subHours($booking->cancellation_notice_hours_snapshot));
    }

    /** @return array<string, mixed> */
    public function snapshot(Booking $booking): array
    {
        $booking->loadMissing(['slotBooking', 'packageBooking.customerPackage', 'user', 'place.organization']);
        $payments = app(BookingPayments::class);
        $state = $this->status($booking);
        $reason = $this->admissionBlocked($booking);
        $access = match ($reason) {
            null => 'available', 'unpaid' => 'payment_required', 'not_started' => 'upcoming',
            'already_checked_in' => 'used', 'exhausted' => 'exhausted',
            'not_confirmed' => $state === 'pending' ? 'awaiting_confirmation' : 'revoked',
            'expired' => 'expired', default => 'revoked',
        };
        $actions = [];
        if ($this->canPay($booking) && app(PaymentService::class)->enabled()) {
            $actions[] = 'pay';
        }
        if ($booking->payments()->whereNotNull('gateway_mode')->where('status', 'pending')->exists()) {
            $actions[] = 'check_payment';
        }
        if ($this->canCancel($booking)) {
            $actions[] = 'cancel';
        }
        if ($this->passBlocked($booking) === null) {
            $actions[] = 'show_qr';
            $actions[] = 'add_to_wallet';
        }

        return [
            'booking_status' => $state, 'payment_status' => $payments->status($booking),
            'payment_needs_review' => $booking->payments()->where('needs_review', true)->exists(),
            'payment_method' => $booking->confirmation_method === 'online' ? 'online' : 'pay_on_arrival',
            'contact_channel' => $booking->contact_channel ?? ($booking->confirmation_method === 'whatsapp' ? 'whatsapp' : null),
            'access_status' => $access, 'blocked_reason' => $reason,
            'pending_expires_at' => $this->deadline($booking)->toIso8601String(),
            'valid_from' => $this->from($booking)?->toIso8601String(), 'valid_until' => $this->until($booking)?->toIso8601String(),
            'remaining_uses' => $booking->packageBooking?->customerPackage?->remaining_sessions,
            'allowed_actions' => $actions,
        ];
    }
}
