<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PackageResource extends DomainModel
{
    protected $table = 'package_resources';

    public $timestamps = false;

    public function package(): BelongsTo
    {
        return $this->belongsTo(Package::class);
    }

    public function resource(): BelongsTo
    {
        return $this->belongsTo(Resource::class);
    }
}
