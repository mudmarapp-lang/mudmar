<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Services\OwnerAccessService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;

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
        ]);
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
