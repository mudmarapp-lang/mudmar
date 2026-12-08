<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\HasMany;

class Category extends DomainModel
{
    protected $table = 'categories';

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
