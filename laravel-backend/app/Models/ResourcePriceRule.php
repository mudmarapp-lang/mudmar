<?php

namespace App\Models;

use App\Casts\WholeRiyal;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ResourcePriceRule extends DomainModel
{
    protected $table = 'resource_price_rules';

    protected function casts(): array
    {
        return [
            'weekday' => 'integer',
            'duration_minutes' => 'integer',
            'price_riyal' => WholeRiyal::class,
        ];
    }

    public function resource(): BelongsTo
    {
        return $this->belongsTo(Resource::class);
    }
}
