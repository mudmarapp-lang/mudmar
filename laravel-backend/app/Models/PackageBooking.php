<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class PackageBooking extends DomainModel
{
    protected $table = 'package_bookings';

    protected function casts(): array
    {
        return [
            'validity_days_snapshot' => 'integer',
            'session_count_snapshot' => 'integer',
            'session_duration_minutes_snapshot' => 'integer',
        ];
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }

    public function package(): BelongsTo
    {
        return $this->belongsTo(Package::class);
    }

    public function customerPackage(): HasOne
    {
        return $this->hasOne(CustomerPackage::class);
    }
}
