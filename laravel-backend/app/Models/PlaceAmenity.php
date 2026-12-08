<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PlaceAmenity extends DomainModel
{
    protected $table = 'place_amenities';

    public $timestamps = false;

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }

    public function amenity(): BelongsTo
    {
        return $this->belongsTo(Amenity::class);
    }
}
