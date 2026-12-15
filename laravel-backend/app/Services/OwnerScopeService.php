<?php

namespace App\Services;

use App\Models\Place;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OwnerScopeService
{
    public function places(User $user, string $permission, ?int $organization = null, ?int $place = null): Builder
    {
        $query = Place::query()->whereHas('organization', fn ($q) => $q->where('is_active', true))
            ->when($organization, fn ($q) => $q->where('places.organization_id', $organization))
            ->when($place, fn ($q) => $q->where('places.id', $place));
        if (! $user->is_active) {
            return $query->whereRaw('FALSE');
        }
        if ($user->is_admin) {
            return $query;
        }

        return $query->whereExists(function ($member) use ($user, $permission): void {
            $member->selectRaw('1')->from('organization_users as m')
                ->whereColumn('m.organization_id', 'places.organization_id')->where('m.user_id', $user->id)->where('m.is_active', true)
                ->where(function ($q) use ($permission): void {
                    $q->where('m.role', 'owner')->orWhereExists(function ($role) use ($permission): void {
                        $role->selectRaw('1')->from('organization_membership_roles as mr')
                            ->join('organization_roles as r', function ($join): void {
                                $join->on('r.id', '=', 'mr.organization_role_id')->on('r.organization_id', '=', 'mr.organization_id');
                            })->whereColumn('mr.organization_user_id', 'm.id')->whereColumn('mr.organization_id', 'm.organization_id')
                            ->whereRaw('r.permissions @> ?::jsonb', [json_encode([$permission])]);
                    });
                })->where(function ($q): void {
                    $q->where('m.role', 'owner')->orWhere('m.access_scope', 'all')->orWhereExists(function ($assigned): void {
                        $assigned->selectRaw('1')->from('organization_member_places as mp')
                            ->whereColumn('mp.organization_user_id', 'm.id')->whereColumn('mp.organization_id', 'm.organization_id')->whereColumn('mp.place_id', 'places.id');
                    });
                });
        });
    }

    /** @return array{organization_id?: int, place_id?: int} */
    public function filters(Request $request): array
    {
        abort_unless($request->user()->is_admin || DB::table('organization_users')->where('user_id', $request->user()->id)->where('is_active', true)->exists(), 403);

        return $request->validate(['organization_id' => 'sometimes|integer|min:1', 'place_id' => 'sometimes|integer|min:1']);
    }

    public function checked(Request $request, string $permission): Builder
    {
        $filters = $this->filters($request);
        $query = $this->places($request->user(), $permission, $filters['organization_id'] ?? null, $filters['place_id'] ?? null);
        if ($filters) {
            abort_unless((clone $query)->exists(), 404);
        }

        return $query;
    }

    public function authorize(User $user, int $place, string $permission): Place
    {
        return $this->places($user, $permission, place: $place)->findOrFail($place);
    }
}
