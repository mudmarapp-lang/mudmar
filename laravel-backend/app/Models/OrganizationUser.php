<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class OrganizationUser extends DomainModel
{
    protected $table = 'organization_users';

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }

    public function roles(): BelongsToMany
    {
        return $this->belongsToMany(OrganizationRole::class, 'organization_membership_roles', 'organization_user_id', 'organization_role_id')->withPivot('organization_id');
    }

    public function places(): BelongsToMany
    {
        return $this->belongsToMany(Place::class, 'organization_member_places', 'organization_user_id', 'place_id')->withPivot('organization_id');
    }

    public function organization(): BelongsTo
    {
        return $this->belongsTo(Organization::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
