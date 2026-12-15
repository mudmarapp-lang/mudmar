<?php

namespace App\Models;

use Database\Factories\OrganizationRoleFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class OrganizationRole extends DomainModel
{
    /** @use HasFactory<OrganizationRoleFactory> */
    use HasFactory;

    protected function casts(): array
    {
        return ['permissions' => 'array'];
    }

    public function organization(): BelongsTo
    {
        return $this->belongsTo(Organization::class);
    }

    public function memberships(): BelongsToMany
    {
        return $this->belongsToMany(OrganizationUser::class, 'organization_membership_roles', 'organization_role_id', 'organization_user_id')->withPivot('organization_id');
    }
}
