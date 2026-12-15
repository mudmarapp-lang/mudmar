<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Models\OrganizationUser;
use App\Models\User;
use App\Services\OwnerAccessService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class OrganizationController extends Controller
{
    public function __construct(private OwnerAccessService $access) {}

    public function index(Request $request): LengthAwarePaginator
    {
        $page = $this->access->pagination($request);

        return Organization::where('is_active', true)
            ->when(! $request->user()->is_admin, fn ($q) => $q->whereHas('memberships', fn ($m) => $m->where('user_id', $request->user()->id)->where('is_active', true)))
            ->when($page['search'], fn ($q, $search) => $q->where('name', 'ilike', '%'.$search.'%'))
            ->orderBy('id')->paginate($page['per_page'])->withQueryString();
    }

    public function access(Request $request, Organization $organization): JsonResponse
    {
        $permissions = $this->access->permissions($request->user(), $organization);
        abort_unless($request->user()->is_admin || $this->access->membership($request->user(), $organization), 403);
        abort_unless($organization->is_active, 403);

        return response()->json([
            'organization_id' => $organization->id,
            'permissions' => $permissions,
            'access_scope' => $this->access->allPlaces($request->user(), $organization) ? 'all' : 'specific',
            'can_create_organization' => $this->canCreate($request->user()),
        ]);
    }

    private function canCreate(User $user): bool
    {
        return $user->is_admin || $user->organizations()->where('organizations.is_active', true)->wherePivot('role', 'owner')->wherePivot('is_active', true)->exists();
    }

    public function store(Request $request): JsonResponse
    {
        return DB::transaction(function () use ($request): JsonResponse {
            User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
            abort_unless($this->canCreate($request->user()), 403);
            $data = $request->validate(['name' => 'required|string|max:255', 'contact_email' => 'nullable|email|max:255', 'contact_phone' => 'nullable|string|max:30', 'idempotency_key' => 'required|uuid']);
            $key = $data['idempotency_key'];
            unset($data['idempotency_key']);
            $hash = hash('sha256', json_encode($data));
            $existing = Organization::where('created_by_id', $request->user()->id)->where('creation_key', $key)->first();
            if ($existing) {
                abort_unless($existing->creation_payload_hash === $hash, 409);

                return response()->json($existing);
            }
            $organization = Organization::create($data + ['slug' => Str::slug($data['name']).'-'.Str::lower(Str::random(12)), 'is_active' => true, 'created_by_id' => $request->user()->id, 'creation_key' => $key, 'creation_payload_hash' => $hash]);
            $role = OrganizationRole::create(['organization_id' => $organization->id, 'name' => 'owner', 'system_key' => 'owner', 'permissions' => array_keys(config('owner-permissions'))]);
            $member = OrganizationUser::create(['organization_id' => $organization->id, 'user_id' => $request->user()->id, 'role' => 'owner', 'access_scope' => 'all', 'is_active' => true]);
            $member->roles()->attach($role->id, ['organization_id' => $organization->id]);

            return response()->json($organization, 201);
        });
    }

    public function show(Request $request, Organization $organization): JsonResponse
    {
        abort_unless($organization->is_active && ($request->user()->is_admin || $this->access->membership($request->user(), $organization)), 403);

        return response()->json($organization);
    }

    public function update(Request $request, Organization $organization): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'organizations.manage', organizationWide: true);
            $organization->update($request->validate(['name' => 'required|string|max:255', 'contact_email' => 'nullable|email|max:255', 'contact_phone' => 'nullable|string|max:30', 'is_active' => 'prohibited', 'created_by_id' => 'prohibited']));

            return response()->json($organization->fresh());
        });
    }

    public function billing(Request $request, Organization $organization): JsonResponse
    {
        $this->access->authorize($request->user(), $organization, 'billing.view', organizationWide: true);

        return response()->json($organization->billing_profile ?? (object) []);
    }

    public function saveBilling(Request $request, Organization $organization): JsonResponse
    {
        return DB::transaction(function () use ($request, $organization): JsonResponse {
            $this->access->lock($organization);
            $this->access->authorize($request->user(), $organization, 'billing.manage', organizationWide: true);
            $data = $request->validate(['legal_name' => 'required|string|max:255', 'registration_number' => 'nullable|string|max:100', 'tax_number' => 'nullable|string|max:50', 'billing_address' => 'required|string|max:1000', 'billing_email' => 'nullable|email|max:255']);
            $organization->update(['billing_profile' => $data]);

            return response()->json($data);
        });
    }

    public function permissions(Request $request, Organization $organization): LengthAwarePaginator
    {
        $this->access->authorize($request->user(), $organization, 'roles.view', organizationWide: true);
        $page = $this->access->pagination($request);
        $items = collect(config('owner-permissions'))->map(fn ($label, $code) => ['code' => $code, 'label' => $label])->values()
            ->when($page['search'], fn ($items, $search) => $items->filter(fn ($item) => str_contains($item['code'], $search) || str_contains($item['label'], $search))->values());
        $number = LengthAwarePaginator::resolveCurrentPage();

        return (new LengthAwarePaginator($items->forPage($number, $page['per_page'])->values(), $items->count(), $page['per_page'], $number, ['path' => $request->url()]))->withQueryString();
    }
}
