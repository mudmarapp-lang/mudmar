<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\HasMany;

class Category extends DomainModel
{
    protected $table = 'categories';

    public function localizedName(): string
    {
        return app()->isLocale('en') && filled($this->name_en) ? $this->name_en : $this->name;
    }

    public function toArray(): array
    {
        $attributes = parent::toArray();
        $attributes['name'] = $this->localizedName();
        if (app()->isLocale('en') && filled($this->description_en)) {
            $attributes['description'] = $this->description_en;
        }

        return $attributes;
    }

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
            'sort_order' => 'integer',
        ];
    }

    public function places(): HasMany
    {
        return $this->hasMany(Place::class);
    }
}
