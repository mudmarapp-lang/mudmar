<?php

namespace App\Models;

use App\Casts\WholeRiyal;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Booking extends DomainModel
{
    protected $hidden = ['reminded_at'];

    protected $table = 'bookings';

    protected function casts(): array
    {
        return [
            'subtotal_riyal' => WholeRiyal::class,
            'tax_riyal' => WholeRiyal::class,
            'total_riyal' => WholeRiyal::class,
            'cancelled_at' => 'datetime',
            'pending_expires_at' => 'datetime',
            'cancellation_notice_hours_snapshot' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }

    public function slotBooking(): HasOne
    {
        return $this->hasOne(SlotBooking::class);
    }

    public function packageBooking(): HasOne
    {
        return $this->hasOne(PackageBooking::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    public function statusHistory(): HasMany
    {
        return $this->hasMany(BookingStatusHistory::class);
    }

    public function review(): HasOne
    {
        return $this->hasOne(Review::class);
    }

    public function accessPasses(): HasMany
    {
        return $this->hasMany(AccessPass::class);
    }
}
