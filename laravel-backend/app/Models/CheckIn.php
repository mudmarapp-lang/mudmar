<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CheckIn extends DomainModel
{
    protected $table = 'check_ins';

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
