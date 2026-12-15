<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Services\OwnerAccessService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class RoleController extends Controller
{
    public function __construct(private OwnerAccessService $access) {}

    public function index(Request $request, Organization $organization): LengthAwarePaginator
    {
        $this->access->authorize($request->user(), $organization, 'roles.view', organizationWide: true);
        $page = $this->access->pagination($request);

        return OrganizationRole::where('organization_id', $organization->id)->withCount('memberships')
            ->when($page['search'], fn ($q, $search) => $q->where('name', 'ilike', '%'.$search.'%'))
            ->orderBy('id')->paginate($page['per_page'])->withQueryString();
    }

    public function show(Request $request, Organization $organization, OrganizationRole $role): JsonResponse
    {
        $this->access->authorize($request->user(), $organization, 'roles.view', organizationWide: true);
        $this->belongs($role, $organization);

        return response()->json($role->loadCount('memberships'));
    }

    public function store(Request $request, Organization $organization): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'roles.manage', organizationWide: true);
            $data = $this->validated($request, $organization);
            $this->access->authorizeGrant($request->user(), $organization, $data['permissions']);
            $role = OrganizationRole::create($data + ['organization_id' => $organization->id]);

            return response()->json($role, 201);
        });
    }

    public function update(Request $request, Organization $organization, OrganizationRole $role): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $role): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'roles.manage', organizationWide: true);
            $this->belongs($role, $organization);
            abort_if($role->system_key === 'owner', 422, 'The owner role is protected.');
            $data = $this->validated($request, $organization, $role);
            $this->access->authorizeGrant($request->user(), $organization, $data['permissions']);
            $role->update($data);

            return response()->json($role->fresh());
        });
    }

    public function destroy(Request $request, Organization $organization, OrganizationRole $role): Response
    {
        return DB::transaction(function () use ($request, $organization, $role): Response {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'roles.manage', organizationWide: true);
            $this->belongs($role, $organization);
            abort_if($role->system_key === 'owner', 422, 'The owner role is protected.');
            $data = $request->validate(['replacement_role_id' => ['nullable', 'integer', Rule::exists('organization_roles', 'id')->where('organization_id', $organization->id)]]);
            $replacement = isset($data['replacement_role_id']) ? OrganizationRole::where('organization_id', $organization->id)->findOrFail($data['replacement_role_id']) : null;
            abort_if($replacement && ($replacement->id === $role->id || $replacement->system_key === 'owner'), 422);
            if ($replacement) {
                $this->access->authorizeGrant($request->user(), $organization, $replacement->permissions);
            }
            $role->memberships()->orderBy('organization_users.id')->chunkById(100, function ($members) use ($role, $replacement, $organization): void {
                foreach ($members as $member) {
                    abort_if($member->role === 'owner', 422, 'Owner memberships are protected.');
                    if ($member->roles()->count() === 1) {
                        abort_unless($replacement, 409, 'Assign a replacement role before removing the last role.');
                        $member->roles()->syncWithoutDetaching([$replacement->id => ['organization_id' => $organization->id]]);
                    }
                    $member->roles()->detach($role->id);
                }
            }, 'organization_users.id', 'id');
            $role->delete();

            return response()->noContent();
        });
    }

    private function belongs(OrganizationRole $role, Organization $organization): void
    {
        abort_unless($role->organization_id === $organization->id, 404);
    }

    /** @return array{name: string, description?: string|null, permissions: list<string>} */
    private function validated(Request $request, Organization $organization, ?OrganizationRole $role = null): array
    {
        return $request->validate([
            'name' => ['required', 'string', 'max:255', Rule::unique('organization_roles')->where('organization_id', $organization->id)->ignore($role)],
            'description' => 'nullable|string|max:2000',
            'permissions' => 'present|array|max:'.count(config('owner-permissions')),
            'permissions.*' => ['string', 'distinct', Rule::in(array_keys(config('owner-permissions')))],
            'organization_id' => 'prohibited', 'system_key' => 'prohibited',
        ]);
    }
}
