<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Resource extends DomainModel
{
    protected $attributes = ['is_active' => true, 'slot_interval_minutes' => 30];

    use SoftDeletes;

    protected $table = 'resources';

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
            'slot_interval_minutes' => 'integer',
        ];
    }

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }

    public function availabilityRules(): HasMany
    {
        return $this->hasMany(ResourceAvailabilityRule::class);
    }

    public function availabilityExceptions(): HasMany
    {
        return $this->hasMany(ResourceAvailabilityException::class);
    }

    public function bookingOptions(): HasMany
    {
        return $this->hasMany(ResourceBookingOption::class);
    }

    public function priceRules(): HasMany
    {
        return $this->hasMany(ResourcePriceRule::class);
    }

    public function slotBookings(): HasMany
    {
        return $this->hasMany(SlotBooking::class);
    }

    public function packages(): BelongsToMany
    {
        return $this->belongsToMany(Package::class, 'package_resources');
    }
}
