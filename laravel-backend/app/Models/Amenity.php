<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class Amenity extends DomainModel
{
    protected $table = 'amenities';

    public function places(): BelongsToMany
    {
        return $this->belongsToMany(Place::class, 'place_amenities');
    }
}
