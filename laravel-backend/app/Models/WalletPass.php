<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class WalletPass extends DomainModel
{
    use HasFactory;

    protected $hidden = ['apple_auth_token', 'snapshot'];

    protected function casts(): array
    {
        return ['apple_auth_token' => 'encrypted', 'snapshot' => 'encrypted:array', 'apple_issued' => 'boolean', 'google_issued' => 'boolean', 'last_synced_at' => 'datetime', 'next_refresh_at' => 'immutable_datetime'];
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }
}
