<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class Amenity extends DomainModel
{
    protected $table = 'amenities';

    public function localizedName(): string
    {
        return app()->isLocale('en') && filled($this->name_en) ? $this->name_en : $this->name;
    }

    public function toArray(): array
    {
        return array_replace(parent::toArray(), ['name' => $this->localizedName()]);
    }

    public function places(): BelongsToMany
    {
        return $this->belongsToMany(Place::class, 'place_amenities');
    }
}
