<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Organization extends DomainModel
{
    use SoftDeletes;

    protected $hidden = ['billing_profile', 'created_by_id', 'creation_key', 'creation_payload_hash'];

    protected $table = 'organizations';

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean', 'billing_profile' => 'array',
        ];
    }

    public function places(): HasMany
    {
        return $this->hasMany(Place::class);
    }

    public function memberships(): HasMany
    {
        return $this->hasMany(OrganizationUser::class);
    }

    public function users(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'organization_users')->withPivot('role')->withTimestamps();
    }
}
