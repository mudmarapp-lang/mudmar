<?php

namespace App\Observers;

use App\Jobs\SyncWalletPass;
use App\Models\AccessPass;
use App\Models\Booking;
use App\Models\CheckIn;
use App\Models\CustomerPackage;
use App\Models\Organization;
use App\Models\Payment;
use App\Models\Place;
use App\Models\Refund;
use App\Models\Resource;
use App\Models\SlotBooking;
use App\Models\User;
use App\Models\WalletPass;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class WalletObserver
{
    public function saved(Model $model): void
    {
        if (($model instanceof User || $model instanceof Organization) && ! $model->wasChanged('is_active')) {
            return;
        }
        if (! $model->wasRecentlyCreated && ! $model->wasChanged(['is_active', 'amount_riyal', 'status', 'cancelled_at', 'activated_at', 'expires_at', 'remaining_sessions', 'starts_at', 'ends_at', 'resource_id', 'name', 'address', 'latitude', 'longitude', 'revoked_at', 'valid_from', 'valid_until', 'needs_review', 'paid_at'])) {
            return;
        }
        DB::afterCommit(function () use ($model) {
            try {
                $query = WalletPass::query()->where(fn ($q) => $q->where('apple_issued', true)->orWhere('google_issued', true));
                if ($model instanceof Place || $model instanceof Resource || $model instanceof User || $model instanceof Organization) {
                    $query->whereHas('booking', fn ($q) => $q->where('status', 'confirmed'));
                }
                if ($model instanceof User) {
                    $query->whereHas('booking', fn ($q) => $q->where('user_id', $model->id));
                } elseif ($model instanceof Organization) {
                    $query->whereHas('booking.place', fn ($q) => $q->where('organization_id', $model->id));
                } elseif ($model instanceof Payment) {
                    $query->where('booking_id', $model->booking_id);
                } elseif ($model instanceof Refund) {
                    $query->where('booking_id', $model->payment?->booking_id);
                } elseif ($model instanceof CheckIn) {
                    $query->where('booking_id', $model->accessPass?->booking_id);
                } elseif ($model instanceof Booking) {
                    $query->where('booking_id', $model->id);
                } elseif ($model instanceof CustomerPackage) {
                    $query->where('booking_id', $model->packageBooking?->booking_id);
                } elseif ($model instanceof SlotBooking) {
                    $query->where('booking_id', $model->booking_id);
                } elseif ($model instanceof AccessPass) {
                    $query->where('booking_id', $model->booking_id ?? $model->customerPackage?->packageBooking?->booking_id);
                } elseif ($model instanceof Place) {
                    $query->whereHas('booking', fn ($q) => $q->where('place_id', $model->id));
                } elseif ($model instanceof Resource) {
                    $query->whereHas('booking.slotBooking', fn ($q) => $q->where('resource_id', $model->id));
                } else {
                    return;
                }
                $query->select('id')->chunkById(100, function ($passes) {
                    foreach ($passes as $pass) {
                        SyncWalletPass::dispatch($pass->id);
                    }
                });
            } catch (\Throwable $exception) {
                report($exception);
            }
        });
    }
}
