<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ResourceAvailabilityRule extends DomainModel
{
    protected $table = 'resource_availability_rules';

    protected function casts(): array
    {
        return [
            'weekday' => 'integer',
        ];
    }

    public function resource(): BelongsTo
    {
        return $this->belongsTo(Resource::class);
    }
}
