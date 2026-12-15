<?php

namespace App\Services;

use App\Models\Organization;
use App\Models\OrganizationUser;
use App\Models\Place;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;

class OwnerAccessService
{
    public function membership(User $user, Organization $organization): ?OrganizationUser
    {
        return OrganizationUser::where('organization_id', $organization->id)->where('user_id', $user->id)->where('is_active', true)->first();
    }

    /** @return list<string> */
    public function permissions(User $user, Organization $organization): array
    {
        if (! $user->is_active || ! $organization->is_active) {
            return [];
        }
        $member = $this->membership($user, $organization);
        if ($user->is_admin || $member?->role === 'owner') {
            return array_keys(config('owner-permissions'));
        }
        if (! $member) {
            return [];
        }

        return $member->roles()->orderBy('organization_roles.id')->limit(20)->get(['organization_roles.id', 'permissions'])->flatMap(fn ($role) => $role->permissions)->unique()->filter(fn ($permission) => array_key_exists($permission, config('owner-permissions')))->sort()->values()->all();
    }

    public function allPlaces(User $user, Organization $organization): bool
    {
        if (! $user->is_active || ! $organization->is_active) {
            return false;
        }
        if ($user->is_admin) {
            return true;
        }
        $member = $this->membership($user, $organization);

        return $member && ($member->role === 'owner' || $member->access_scope === 'all');
    }

    public function places(User $user, Organization $organization): Builder
    {
        $query = Place::query()->where('organization_id', $organization->id);
        if ($this->allPlaces($user, $organization)) {
            return $query;
        }
        $member = $this->membership($user, $organization);
        if (! $member) {
            return $query->whereRaw('1 = 0');
        }

        return $query->whereIn('places.id', $member->places()->select('places.id'));
    }

    public function authorize(User $user, Organization $organization, string $permission, ?Place $place = null, bool $organizationWide = false): void
    {
        abort_unless(in_array($permission, $this->permissions($user, $organization), true), 403);
        if ($organizationWide) {
            abort_unless($this->allPlaces($user, $organization), 403, 'Organization-wide access is required for this operation.');
        }
        if ($place) {
            abort_unless($place->organization_id === $organization->id && $this->places($user, $organization)->whereKey($place->id)->exists(), 404);
        }
    }

    /** @param list<string> $permissions */
    public function authorizeGrant(User $actor, Organization $organization, array $permissions): void
    {
        abort_if(array_diff($permissions, $this->permissions($actor, $organization)) !== [], 403, 'You cannot grant permissions you do not hold.');
    }

    /** Serializes permission and membership changes within an organization. */
    public function lock(Organization $organization): void
    {
        Organization::whereKey($organization->id)->lockForUpdate()->firstOrFail();
    }

    /** @return array{per_page: int, search: string|null} */
    public function pagination(Request $request): array
    {
        $data = $request->validate(['per_page' => 'sometimes|integer|min:1|max:100', 'page' => 'sometimes|integer|min:1', 'search' => 'nullable|string|max:100']);

        return ['per_page' => (int) ($data['per_page'] ?? 25), 'search' => $data['search'] ?? null];
    }

    /** @return array<string, mixed> */
    public function memberPayload(OrganizationUser $member): array
    {
        $member->loadMissing('user');

        return [
            'id' => $member->id, 'user_id' => $member->user_id,
            'name' => $member->display_name ?? $member->user->name,
            'email' => $member->user->email,
            'is_owner' => $member->role === 'owner', 'is_active' => $member->is_active,
            'access_scope' => $member->role === 'owner' ? 'all' : $member->access_scope,
            'role_ids' => $member->roles()->orderBy('organization_roles.id')->limit(20)->pluck('organization_roles.id'),
            'place_ids' => $member->places()->orderBy('places.id')->limit(100)->pluck('places.id'),
        ];
    }
}
