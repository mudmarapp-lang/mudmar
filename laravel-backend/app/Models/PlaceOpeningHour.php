<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PlaceOpeningHour extends DomainModel
{
    protected $table = 'place_opening_hours';

    protected function casts(): array
    {
        return [
            'weekday' => 'integer',
        ];
    }

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }
}
