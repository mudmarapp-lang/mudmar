<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Models\OrganizationUser;
use App\Models\User;
use App\Services\OwnerAccessService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;

class MemberController extends Controller
{
    public function __construct(private OwnerAccessService $access) {}

    public function index(Request $request, Organization $organization): LengthAwarePaginator
    {
        $this->access->authorize($request->user(), $organization, 'users.view', organizationWide: true);
        $page = $this->access->pagination($request);
        $filters = $request->validate([
            'place_id' => ['nullable', 'integer', Rule::exists('places', 'id')->where('organization_id', $organization->id)->whereNull('deleted_at')],
            'role_id' => ['nullable', 'integer', Rule::exists('organization_roles', 'id')->where('organization_id', $organization->id)],
            'is_active' => 'sometimes|boolean',
        ]);

        return OrganizationUser::where('organization_id', $organization->id)->with('user')
            ->when($page['search'], fn ($q, $search) => $q->where(fn ($q) => $q->where('display_name', 'ilike', '%'.$search.'%')->orWhereHas('user', fn ($u) => $u->where('name', 'ilike', '%'.$search.'%')->orWhere('email', 'ilike', '%'.$search.'%'))))
            ->when($filters['place_id'] ?? null, fn ($q, $place) => $q->where(fn ($q) => $q->where('role', 'owner')->orWhere('access_scope', 'all')->orWhereHas('places', fn ($p) => $p->where('places.id', $place))))
            ->when($filters['role_id'] ?? null, fn ($q, $role) => $q->whereHas('roles', fn ($r) => $r->where('organization_roles.id', $role)))
            ->when(array_key_exists('is_active', $filters), fn ($q) => $q->where('is_active', $filters['is_active']))
            ->orderBy('id')->paginate($page['per_page'])->withQueryString()->through(fn ($member) => $this->access->memberPayload($member));
    }

    public function show(Request $request, Organization $organization, OrganizationUser $member): JsonResponse
    {
        $this->access->authorize($request->user(), $organization, 'users.view', organizationWide: true);
        $this->belongs($member, $organization);

        return response()->json($this->access->memberPayload($member));
    }

    public function store(Request $request, Organization $organization): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'users.manage', organizationWide: true);
            $identity = $request->validate([
                'user_id' => 'nullable|integer|exists:users,id',
                'name' => 'required|string|max:255',
                'email' => 'required_without:user_id|nullable|email|max:255',
                'phone' => ['nullable', 'string', 'max:30', Rule::unique('users', 'phone')],
                'password' => 'nullable|string|min:12|max:255',
                'link_existing' => 'sometimes|boolean',
            ]);
            $user = isset($identity['user_id']) ? User::findOrFail($identity['user_id']) : User::where('email', $identity['email'])->first();
            if ($user) {
                abort_unless(isset($identity['user_id']) || $request->boolean('link_existing'), 422, 'Link the existing account explicitly.');
                abort_if($request->filled('password') || $request->filled('phone'), 422, 'Existing account credentials and contact information cannot be changed here.');
                abort_if($user->is_admin && ! $request->user()->is_admin, 403);
            } else {
                abort_unless($request->filled('password'), 422, 'A password of at least 12 characters is required for a new account.');
                $user = User::create(collect($identity)->only(['name', 'email', 'phone', 'password'])->all());
            }
            abort_if(OrganizationUser::where('organization_id', $organization->id)->where('user_id', $user->id)->exists(), 422, 'This user is already a member.');
            $data = $this->assignments($request->all(), $organization);
            $this->grantable($request, $organization, $data);
            $member = OrganizationUser::create([
                'organization_id' => $organization->id, 'user_id' => $user->id, 'role' => 'staff',
                'display_name' => $identity['name'], 'access_scope' => $data['access_scope'], 'is_active' => $data['is_active'] ?? true,
            ]);
            $this->sync($member, $data);

            return response()->json($this->access->memberPayload($member), 201);
        });
    }

    public function update(Request $request, Organization $organization, OrganizationUser $member): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization, $member): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'users.manage', organizationWide: true);
            $this->belongs($member, $organization);
            abort_if($member->role === 'owner', 422, 'Owner membership cannot be removed, disabled or downgraded.');
            $request->validate(['email' => 'prohibited', 'password' => 'prohibited', 'phone' => 'prohibited', 'user_id' => 'prohibited']);
            $data = $this->assignments(array_merge([
                'name' => $member->display_name, 'access_scope' => $member->access_scope, 'is_active' => $member->is_active,
                'role_ids' => $member->roles()->orderBy('organization_roles.id')->limit(20)->pluck('organization_roles.id')->all(),
                'place_ids' => $member->places()->orderBy('places.id')->limit(100)->pluck('places.id')->all(),
            ], $request->all()), $organization);
            $this->grantable($request, $organization, $data);
            $member->update(['display_name' => $data['name'] ?? $member->display_name, 'access_scope' => $data['access_scope'], 'is_active' => $data['is_active']]);
            $this->sync($member, $data);

            return response()->json($this->access->memberPayload($member->fresh()));
        });
    }

    public function destroy(Request $request, Organization $organization, OrganizationUser $member): Response
    {
        return DB::transaction(function () use ($request, $organization, $member): Response {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'users.manage', organizationWide: true);
            $this->belongs($member, $organization);
            abort_if($member->role === 'owner', 422, 'Owner membership is protected.');
            $member->delete();

            return response()->noContent();
        });
    }

    private function belongs(OrganizationUser $member, Organization $organization): void
    {
        abort_unless($member->organization_id === $organization->id, 404);
    }

    /** @return array<string, mixed> */
    private function assignments(array $input, Organization $organization): array
    {
        return Validator::make($input, [
            'name' => 'nullable|string|max:255',
            'access_scope' => ['required', Rule::in(['all', 'specific'])],
            'is_active' => 'sometimes|boolean',
            'role_ids' => 'required|array|min:1|max:20',
            'role_ids.*' => ['required', 'integer', 'distinct', Rule::exists('organization_roles', 'id')->where('organization_id', $organization->id)],
            'place_ids' => ['required_if:access_scope,specific', 'array', 'max:100', Rule::prohibitedIf(($input['access_scope'] ?? null) === 'all' && ! empty($input['place_ids']))],
            'place_ids.*' => ['required', 'integer', 'distinct', Rule::exists('places', 'id')->where('organization_id', $organization->id)->whereNull('deleted_at')],
            'organization_id' => 'prohibited', 'is_admin' => 'prohibited', 'role' => 'prohibited',
        ])->validate();
    }

    /** @param array<string, mixed> $data */
    private function grantable(Request $request, Organization $organization, array $data): void
    {
        foreach (OrganizationRole::where('organization_id', $organization->id)->whereIn('id', $data['role_ids'])->get() as $role) {
            abort_if($role->system_key === 'owner', 422, 'Owner status cannot be assigned through a role.');
            $this->access->authorizeGrant($request->user(), $organization, $role->permissions);
        }
    }

    /** @param array<string, mixed> $data */
    private function sync(OrganizationUser $member, array $data): void
    {
        $pivot = ['organization_id' => $member->organization_id];
        $member->roles()->sync(array_fill_keys($data['role_ids'], $pivot));
        $member->places()->sync($data['access_scope'] === 'specific' ? array_fill_keys($data['place_ids'], $pivot) : []);
        AuditLog::create([
            'user_id' => auth()->id(), 'action' => 'access_updated', 'subject_type' => $member->getMorphClass(), 'subject_id' => $member->id,
            'changes' => ['access_scope' => $data['access_scope'], 'role_ids' => $data['role_ids'], 'place_ids' => $data['access_scope'] === 'specific' ? $data['place_ids'] : []],
            'ip_address' => app()->runningInConsole() ? null : request()->ip(),
        ]);
    }
}
