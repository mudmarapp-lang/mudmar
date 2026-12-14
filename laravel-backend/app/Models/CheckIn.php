<?php

namespace App\Models;

use App\Services\BookingAccessService;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CheckIn extends DomainModel
{
    protected $table = 'check_ins';

    protected static function booted(): void
    {
        static::creating(function (self $checkIn) {
            $pass = $checkIn->accessPass;
            abort_unless($pass && app(BookingAccessService::class)->valid($pass), 422, 'Access pass is not valid.');
        });
    }

    protected function casts(): array
    {
        return [
            'checked_in_at' => 'datetime',
        ];
    }

    public function accessPass(): BelongsTo
    {
        return $this->belongsTo(AccessPass::class);
    }

    public function verifier(): BelongsTo
    {
        return $this->belongsTo(User::class, 'verified_by');
    }
}
