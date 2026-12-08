<?php

namespace App\Models;

use App\Casts\WholeRiyal;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Refund extends DomainModel
{
    protected $table = 'refunds';

    protected function casts(): array
    {
        return [
            'amount_riyal' => WholeRiyal::class,
        ];
    }

    public function payment(): BelongsTo
    {
        return $this->belongsTo(Payment::class);
    }
}
