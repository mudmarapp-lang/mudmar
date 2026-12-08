<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PackageUsage extends DomainModel
{
    protected $table = 'package_usage';

    protected function casts(): array
    {
        return [
            'used_at' => 'datetime',
            'reversed_at' => 'datetime',
            'sessions_used' => 'integer',
        ];
    }

    public function customerPackage(): BelongsTo
    {
        return $this->belongsTo(CustomerPackage::class);
    }

    public function slotBooking(): BelongsTo
    {
        return $this->belongsTo(SlotBooking::class);
    }
}
