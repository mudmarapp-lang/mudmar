<?php

namespace App\Services;

use App\Models\AccessPass;
use App\Models\Booking;
use App\Models\WalletPass;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class WalletService
{
    public function __construct(private BookingAccessService $access) {}

    public function issue(Booking $booking, string $provider): WalletPass
    {
        $this->access->issue($booking);
        $pass = WalletPass::firstOrCreate(['booking_id' => $booking->id], ['serial' => (string) Str::uuid(), 'apple_auth_token' => Str::random(64)]);
        $pass->update([$provider.'_issued' => true]);

        return $this->refresh($pass);
    }

    public function refresh(WalletPass $pass): WalletPass
    {
        return DB::transaction(function () use ($pass) {
            $pass = WalletPass::query()->lockForUpdate()->findOrFail($pass->id);
            if ($this->access->eligible($pass->booking)) {
                $this->access->issue($pass->booking);
            }
            $data = $this->snapshot($pass->booking->fresh());
            $hash = hash('sha256', json_encode($data, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE));
            $pass->next_refresh_at = $this->nextRefresh($data);
            if ($hash !== $pass->snapshot_hash) {
                $cursor = DB::table('wallet_change_cursor')->where('id', 1)->lockForUpdate()->first();
                $changeId = $cursor->value + 1;
                DB::table('wallet_change_cursor')->where('id', 1)->update(['value' => $changeId]);
                $pass->update(['snapshot' => $data, 'snapshot_hash' => $hash, 'change_id' => $changeId]);
            }

            if ($pass->isDirty('next_refresh_at')) {
                $pass->save();
            }

            return $pass;
        });
    }

    private function nextRefresh(array $snapshot): ?CarbonImmutable
    {
        if ($snapshot['booking_status'] !== 'confirmed' || ! $snapshot['until']) {
            return null;
        }
        $until = CarbonImmutable::parse($snapshot['until']);
        if ($snapshot['from'] && ($start = CarbonImmutable::parse($snapshot['from']))->isFuture()) {
            return $start->min($until);
        }
        if ($snapshot['type'] === 'package' && $snapshot['access_status'] === 'used') {
            return CarbonImmutable::tomorrow('Asia/Riyadh')->min($until);
        }

        return $until;
    }

    public function snapshot(Booking $booking): array
    {
        $booking->load(['place', 'slotBooking.resource', 'packageBooking.customerPackage']);
        $membership = $booking->packageBooking?->customerPackage;
        $from = $booking->type === 'slot' ? $booking->slotBooking?->starts_at : $membership?->activated_at;
        $until = $booking->type === 'slot' ? $booking->slotBooking?->ends_at : $membership?->expires_at;
        $from = $from?->copy()->setTimezone('Asia/Riyadh');
        $until = $until?->copy()->setTimezone('Asia/Riyadh');
        $eligible = $this->access->eligible($booking);
        $code = $from && $until ? $this->access->code($booking) : null;
        $revoked = $code !== null && AccessPass::where('token_hash', hash('sha256', $code))->whereNotNull('revoked_at')->exists();
        $lifecycle = app(BookingLifecycle::class)->snapshot($booking);
        $state = $lifecycle['booking_status'];
        if ($state === 'confirmed') {
            $state = match ($lifecycle['access_status']) {
                'available' => 'active', 'payment_required' => 'payment_required', 'upcoming' => 'upcoming', 'used' => 'used',
                default => $revoked ? 'revoked' : 'expired',
            };
        }
        $labels = ['pending' => 'بانتظار التأكيد', 'confirmed' => 'مؤكد', 'active' => 'نشط', 'completed' => 'مكتمل', 'cancelled' => 'ملغى', 'expired' => 'منتهي', 'revoked' => 'غير صالح', 'payment_required' => 'يجب الدفع قبل الدخول', 'upcoming' => 'الدخول عند وقت البداية', 'used' => 'تم تسجيل الدخول'];
        $place = $booking->place;
        $destination = $place->latitude !== null && $place->longitude !== null ? $place->latitude.','.$place->longitude : $place->name.' '.$place->address;

        return [
            'booking_status' => $lifecycle['booking_status'], 'payment_status' => $lifecycle['payment_status'],
            'access_status' => $lifecycle['access_status'], 'blocked_reason' => $lifecycle['blocked_reason'],
            'type' => $booking->type, 'reference' => $booking->reference,
            'place' => $place->name, 'address' => $place->address ?? '',
            'latitude' => $place->latitude, 'longitude' => $place->longitude,
            'directions' => 'https://www.google.com/maps/dir/?api=1&destination='.rawurlencode($destination),
            'detail' => $booking->type === 'slot' ? ($booking->slotBooking?->resource?->name ?? 'حجز موعد') : ($booking->packageBooking?->name_snapshot ?? 'اشتراك'),
            'from' => $from?->toIso8601String(), 'until' => $until?->toIso8601String(),
            'window' => $from && $until ? ($booking->type === 'slot' ? $from->format('Y/m/d H:i').' — '.$until->format('H:i') : $until->format('Y/m/d H:i')) : '',
            'state' => $state, 'status' => $labels[$state] ?? 'غير نشط',
            'valid' => $eligible && ! $revoked, 'code' => $eligible && ! $revoked ? $code : null,
            'remaining_sessions' => $membership?->remaining_sessions,
        ];
    }
}
