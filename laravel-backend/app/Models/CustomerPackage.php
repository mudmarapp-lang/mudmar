<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class CustomerPackage extends DomainModel
{
    protected $table = 'customer_packages';

    protected function casts(): array
    {
        return [
            'activated_at' => 'datetime',
            'expires_at' => 'datetime',
            'remaining_sessions' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function package(): BelongsTo
    {
        return $this->belongsTo(Package::class);
    }

    public function packageBooking(): BelongsTo
    {
        return $this->belongsTo(PackageBooking::class);
    }

    public function usage(): HasMany
    {
        return $this->hasMany(PackageUsage::class);
    }

    public function accessPasses(): HasMany
    {
        return $this->hasMany(AccessPass::class);
    }
}
