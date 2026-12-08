<?php

namespace App\Models;

use App\Casts\WholeRiyal;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Package extends DomainModel
{
    protected $attributes = ['is_active' => true];

    use SoftDeletes;

    protected $table = 'packages';

    protected function casts(): array
    {
        return [
            'price_riyal' => WholeRiyal::class,
            'is_active' => 'boolean',
            'validity_days' => 'integer',
            'session_count' => 'integer',
            'session_duration_minutes' => 'integer',
        ];
    }

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }

    public function packageBookings(): HasMany
    {
        return $this->hasMany(PackageBooking::class);
    }

    public function customerPackages(): HasMany
    {
        return $this->hasMany(CustomerPackage::class);
    }

    public function resources(): BelongsToMany
    {
        return $this->belongsToMany(Resource::class, 'package_resources');
    }
}
