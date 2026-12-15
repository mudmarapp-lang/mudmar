<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Models\OrganizationUser;
use App\Models\Place;
use App\Models\Resource;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class OwnerAccessTest extends TestCase
{
    use RefreshDatabase;

    private Organization $organization;

    private User $owner;

    private OrganizationUser $ownerMembership;

    private Place $first;

    private Place $second;

    protected function setUp(): void
    {
        parent::setUp();
        $this->organization = Organization::create(['name' => 'Owner workspace', 'slug' => 'owner-workspace', 'is_active' => true]);
        $this->owner = User::factory()->create();
        $this->ownerMembership = OrganizationUser::create(['organization_id' => $this->organization->id, 'user_id' => $this->owner->id, 'role' => 'owner', 'access_scope' => 'all']);
        $this->first = $this->place('first');
        $this->second = $this->place('second');
    }

    public function test_guests_and_customers_cannot_access_owner_management(): void
    {
        $this->getJson($this->url('/roles'))->assertUnauthorized();
        $this->actingAs(User::factory()->create(), 'sanctum')->getJson($this->url('/roles'))->assertForbidden();
        $this->getJson($this->url('/places'))->assertForbidden();
        $this->getJson('/api/v1/owner/organizations')->assertOk()->assertJsonPath('total', 0);
    }

    public function test_owner_can_create_read_update_and_delete_roles_with_validated_permissions(): void
    {
        $this->actingAs($this->owner, 'sanctum');
        $response = $this->postJson($this->url('/roles'), ['name' => 'Reception', 'permissions' => ['places.view', 'bookings.view']])->assertCreated();
        $id = $response->json('id');
        $this->getJson($this->url('/roles/'.$id))->assertOk()->assertJsonPath('name', 'Reception');
        $this->patchJson($this->url('/roles/'.$id), ['name' => 'Front desk', 'permissions' => ['places.view']])->assertOk()->assertJsonCount(1, 'permissions');
        $this->postJson($this->url('/roles'), ['name' => 'Bad', 'permissions' => ['root.anything']])->assertUnprocessable();
        $this->postJson($this->url('/roles'), ['name' => 'Forged', 'permissions' => [], 'system_key' => 'owner'])->assertUnprocessable();
        $this->deleteJson($this->url('/roles/'.$id))->assertNoContent();
        $this->assertDatabaseMissing('organization_roles', ['id' => $id]);
    }

    public function test_selected_place_scope_is_enforced_for_lists_details_and_writes(): void
    {
        $staff = User::factory()->create();
        $role = $this->role(['places.view', 'places.manage', 'resources.view', 'resources.manage']);
        $member = $this->member($staff, [$role], [$this->first]);
        $resource = Resource::create(['place_id' => $this->second->id, 'name' => 'Hidden resource']);
        $this->actingAs($staff, 'sanctum');
        $this->getJson($this->url('/places'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $this->first->id);
        $this->getJson($this->url('/places/'.$this->second->id))->assertNotFound();
        $this->patchJson($this->url('/places/'.$this->second->id), ['name' => 'Changed'])->assertNotFound();
        $this->getJson($this->url('/places/'.$this->second->id.'/resources/'.$resource->id))->assertNotFound();
        $this->postJson($this->url('/places'), ['name' => 'Unauthorized new place'])->assertForbidden();
        $this->patchJson($this->url('/places/'.$this->first->id), ['name' => 'Allowed change'])->assertOk();
        $this->actingAs($this->owner, 'sanctum')->patchJson($this->url('/users/'.$member->id), ['place_ids' => [$this->second->id]])->assertOk();
        $this->actingAs($staff, 'sanctum')->getJson($this->url('/places/'.$this->first->id))->assertNotFound();
        $this->getJson($this->url('/places/'.$this->second->id))->assertOk();
    }

    public function test_all_place_access_includes_future_places_and_can_be_changed_to_specific(): void
    {
        $role = $this->role(['places.view']);
        $staff = User::factory()->create();
        $member = $this->member($staff, [$role], [], 'all');
        $third = $this->place('future');
        $this->actingAs($staff, 'sanctum')->getJson($this->url('/places'))->assertOk()->assertJsonPath('total', 3);
        $this->getJson($this->url('/places/'.$third->id))->assertOk();
        $this->actingAs($this->owner, 'sanctum')->patchJson($this->url('/users/'.$member->id), ['access_scope' => 'specific', 'place_ids' => [$this->first->id]])->assertOk();
        $this->actingAs($staff, 'sanctum')->getJson($this->url('/places'))->assertOk()->assertJsonPath('total', 1);
        $this->actingAs($this->owner, 'sanctum')->patchJson($this->url('/users/'.$member->id), ['access_scope' => 'all', 'place_ids' => []])->assertOk();
        $this->assertDatabaseCount('organization_member_places', 0);
    }

    public function test_permissions_are_unioned_and_revocations_apply_to_existing_sessions(): void
    {
        $reader = $this->role(['places.view', 'resources.view']);
        $writer = $this->role(['resources.manage'], 'Writer');
        $staff = User::factory()->create();
        $member = $this->member($staff, [$reader, $writer], [$this->first]);
        $payload = ['name' => 'Court', 'slot_interval_minutes' => 30, 'is_active' => true];
        $this->actingAs($staff, 'sanctum')->postJson($this->url('/places/'.$this->first->id.'/resources'), $payload)->assertCreated();
        $writer->update(['permissions' => []]);
        $this->postJson($this->url('/places/'.$this->first->id.'/resources'), $payload)->assertForbidden();
        $this->actingAs($this->owner, 'sanctum')->patchJson($this->url('/users/'.$member->id), ['is_active' => false])->assertOk();
        $this->actingAs($staff, 'sanctum')->getJson($this->url('/places'))->assertForbidden();
    }

    public function test_membership_crud_preserves_global_customer_identity_and_history(): void
    {
        $role = $this->role(['places.view']);
        $this->actingAs($this->owner, 'sanctum');
        $created = $this->postJson($this->url('/users'), [
            'name' => 'New colleague', 'email' => 'colleague@example.test', 'password' => 'Owner-Test-Password1!',
            'access_scope' => 'specific', 'place_ids' => [$this->first->id], 'role_ids' => [$role->id],
        ])->assertCreated();
        $id = $created->json('id');
        $userId = $created->json('user_id');
        $this->getJson($this->url('/users/'.$id))->assertOk()->assertJsonPath('email', 'colleague@example.test');
        $this->patchJson($this->url('/users/'.$id), ['name' => 'Workspace name'])->assertOk()->assertJsonPath('name', 'Workspace name');
        $this->assertDatabaseHas('users', ['id' => $userId, 'name' => 'New colleague', 'is_admin' => false]);
        $this->patchJson($this->url('/users/'.$id), ['email' => 'hijack@example.test'])->assertUnprocessable();
        $this->deleteJson($this->url('/users/'.$id))->assertNoContent();
        $this->assertDatabaseHas('users', ['id' => $userId]);
        $this->assertDatabaseMissing('organization_users', ['id' => $id]);
        $this->actingAs(User::findOrFail($userId), 'sanctum')->getJson($this->url('/places'))->assertForbidden();
    }

    public function test_cross_organization_assignments_and_nested_ids_are_rejected(): void
    {
        $other = Organization::create(['name' => 'Other', 'slug' => 'other']);
        $foreignPlace = $this->place('foreign', $other);
        $foreignRole = OrganizationRole::factory()->create(['organization_id' => $other->id]);
        $role = $this->role(['places.view']);
        $staff = User::factory()->create();
        $member = $this->member($staff, [$role], [$this->first]);
        $foreignMember = OrganizationUser::create(['organization_id' => $other->id, 'user_id' => $staff->id, 'role' => 'staff']);
        $this->actingAs($this->owner, 'sanctum');
        $this->patchJson($this->url('/users/'.$member->id), ['role_ids' => [$foreignRole->id]])->assertUnprocessable();
        $this->patchJson($this->url('/users/'.$member->id), ['place_ids' => [$foreignPlace->id]])->assertUnprocessable();
        $this->getJson($this->url('/roles/'.$foreignRole->id))->assertNotFound();
        $this->getJson($this->url('/users/'.$foreignMember->id))->assertNotFound();
        $this->getJson($this->url('/places/'.$foreignPlace->id))->assertNotFound();
        $this->getJson('/api/v1/owner/organizations/'.$other->id.'/roles')->assertForbidden();
        try {
            DB::transaction(fn () => $member->places()->attach($foreignPlace->id, ['organization_id' => $this->organization->id]));
            $this->fail('Composite place scope constraint did not reject a foreign place.');
        } catch (QueryException) {
            $this->assertDatabaseMissing('organization_member_places', ['organization_user_id' => $member->id, 'place_id' => $foreignPlace->id]);
        }
    }

    public function test_role_deletion_requires_a_replacement_if_it_would_leave_a_member_without_roles(): void
    {
        $role = $this->role(['places.view']);
        $replacement = $this->role(['places.view'], 'Replacement');
        $member = $this->member(User::factory()->create(), [$role], [$this->first]);
        $this->actingAs($this->owner, 'sanctum')->deleteJson($this->url('/roles/'.$role->id))->assertConflict();
        $this->deleteJson($this->url('/roles/'.$role->id), ['replacement_role_id' => $replacement->id])->assertNoContent();
        $this->assertSame([$replacement->id], $member->roles()->pluck('organization_roles.id')->all());
        $this->assertDatabaseMissing('organization_roles', ['id' => $role->id]);
    }

    public function test_deleting_one_of_multiple_roles_keeps_other_roles(): void
    {
        $role = $this->role(['places.view']);
        $remaining = $this->role(['bookings.view'], 'Remaining');
        $member = $this->member(User::factory()->create(), [$role, $remaining], [$this->first]);
        $this->actingAs($this->owner, 'sanctum')->deleteJson($this->url('/roles/'.$role->id))->assertNoContent();
        $this->assertSame([$remaining->id], $member->roles()->pluck('organization_roles.id')->all());
    }

    public function test_owner_membership_and_owner_role_cannot_be_downgraded_or_deleted(): void
    {
        $ownerRole = OrganizationRole::factory()->create(['organization_id' => $this->organization->id, 'system_key' => 'owner']);
        $this->actingAs($this->owner, 'sanctum');
        $this->deleteJson($this->url('/users/'.$this->ownerMembership->id))->assertUnprocessable();
        $this->patchJson($this->url('/users/'.$this->ownerMembership->id), ['is_active' => false])->assertUnprocessable();
        $this->deleteJson($this->url('/roles/'.$ownerRole->id))->assertUnprocessable();
        $this->patchJson($this->url('/roles/'.$ownerRole->id), ['name' => 'Changed', 'permissions' => []])->assertUnprocessable();
    }

    public function test_delegated_administrators_cannot_grant_permissions_they_do_not_hold(): void
    {
        $role = $this->role(['places.view', 'roles.view', 'roles.manage', 'users.manage']);
        $staff = User::factory()->create();
        $this->member($staff, [$role], [], 'all');
        $this->actingAs($staff, 'sanctum');
        $this->postJson($this->url('/roles'), ['name' => 'Escalation', 'permissions' => ['places.manage']])->assertForbidden();
        $this->postJson($this->url('/roles'), ['name' => 'Read only', 'permissions' => ['places.view']])->assertCreated();
        $powerful = $this->role(['places.manage'], 'Powerful');
        $this->postJson($this->url('/users'), ['name' => 'Target', 'user_id' => User::factory()->create()->id, 'role_ids' => [$powerful->id], 'access_scope' => 'all'])->assertForbidden();
        $this->assertDatabaseMissing('organization_roles', ['name' => 'Escalation']);
    }

    public function test_scoped_user_administration_and_privileged_field_injection_are_rejected(): void
    {
        $role = $this->role(['users.manage', 'users.view', 'roles.view', 'places.view']);
        $staff = User::factory()->create();
        $this->member($staff, [$role], [$this->first]);
        $this->actingAs($staff, 'sanctum')->getJson($this->url('/users'))->assertForbidden();
        $this->getJson($this->url('/roles'))->assertForbidden();
        $this->actingAs($this->owner, 'sanctum')->postJson($this->url('/users'), [
            'name' => 'Injected', 'email' => 'injected@example.test', 'password' => 'Owner-Test-Password1!',
            'access_scope' => 'all', 'role_ids' => [$role->id], 'is_admin' => true,
        ])->assertUnprocessable();
        $this->assertDatabaseMissing('users', ['email' => 'injected@example.test']);
    }

    public function test_lists_validate_page_size_and_preserve_search_and_place_filters(): void
    {
        $role = $this->role(['places.view'], 'Search role');
        $this->role(['places.view'], 'Unrelated');
        $this->member(User::factory()->create(), [$role], [$this->first]);
        $this->member(User::factory()->create(), [$role], [], 'all');
        $this->actingAs($this->owner, 'sanctum');
        foreach (['/roles', '/users', '/places', '/permissions'] as $path) {
            $this->getJson($this->url($path.'?per_page=101'))->assertUnprocessable();
            $this->getJson($this->url($path.'?per_page=0'))->assertUnprocessable();
        }
        $this->getJson($this->url('/roles?search=Search&per_page=1'))->assertOk()->assertJsonPath('total', 1)->assertJsonPath('data.0.name', 'Search role');
        $page = $this->getJson($this->url('/users?place_id='.$this->first->id.'&role_id='.$role->id.'&per_page=1'))->assertOk()->assertJsonPath('total', 2);
        $this->assertStringContainsString('place_id=', $page->json('next_page_url'));
        $this->getJson($page->json('next_page_url'))->assertOk()->assertJsonPath('current_page', 2)->assertJsonCount(1, 'data');
    }

    public function test_owner_password_login_requires_an_active_membership_or_platform_admin(): void
    {
        $this->owner->update(['email' => 'owner-login@example.test', 'password' => 'Owner-Test-Password1!']);
        $this->postJson('/api/v1/owner/login', ['email' => $this->owner->email, 'password' => 'Owner-Test-Password1!'])->assertOk()->assertJsonStructure(['token', 'user']);
        $customer = User::factory()->create(['password' => 'Owner-Test-Password1!']);
        $this->postJson('/api/v1/owner/login', ['email' => $customer->email, 'password' => 'Owner-Test-Password1!'])->assertUnprocessable();
        $this->ownerMembership->update(['is_active' => false]);
        $this->postJson('/api/v1/owner/login', ['email' => $this->owner->email, 'password' => 'Owner-Test-Password1!'])->assertUnprocessable();
    }

    public function test_legacy_owner_migration_preserves_ownership_but_does_not_grant_staff_all_places(): void
    {
        $migration = require database_path('migrations/2026_12_15_230115_create_owner_access_tables.php');
        $migration->down();
        $staff = User::factory()->create();
        DB::table('organization_users')->insert(['organization_id' => $this->organization->id, 'user_id' => $staff->id, 'role' => 'staff', 'created_at' => now(), 'updated_at' => now()]);
        $migration->up();
        $this->assertDatabaseHas('organization_users', ['user_id' => $this->owner->id, 'access_scope' => 'all']);
        $this->assertDatabaseHas('organization_users', ['user_id' => $staff->id, 'access_scope' => 'specific']);
        $this->assertDatabaseCount('organization_membership_roles', 2);
        $this->actingAs($this->owner, 'sanctum')->getJson($this->url('/roles'))->assertOk()->assertJsonPath('total', 3);
        $this->actingAs($staff, 'sanctum')->getJson($this->url('/places'))->assertOk()->assertJsonPath('total', 0);
    }

    private function url(string $path): string
    {
        return '/api/v1/owner/organizations/'.$this->organization->id.$path;
    }

    private function place(string $slug, ?Organization $organization = null): Place
    {
        $category = Category::firstOrCreate(['slug' => 'owner-padel'], ['name' => 'Padel']);

        return Place::create(['organization_id' => ($organization ?? $this->organization)->id, 'category_id' => $category->id, 'name' => $slug, 'slug' => $slug, 'address' => 'Riyadh', 'city' => 'Riyadh', 'status' => 'published', 'booking_type' => 'both']);
    }

    private function role(array $permissions, string $name = 'Operator'): OrganizationRole
    {
        return OrganizationRole::factory()->create(['organization_id' => $this->organization->id, 'name' => $name, 'permissions' => $permissions]);
    }

    private function member(User $user, array $roles, array $places, string $scope = 'specific'): OrganizationUser
    {
        $member = OrganizationUser::create(['organization_id' => $this->organization->id, 'user_id' => $user->id, 'role' => 'staff', 'access_scope' => $scope, 'is_active' => true]);
        $pivot = ['organization_id' => $this->organization->id];
        $member->roles()->attach(array_fill_keys(array_map(fn ($role) => $role->id, $roles), $pivot));
        $member->places()->attach(array_fill_keys(array_map(fn ($place) => $place->id, $places), $pivot));

        return $member;
    }
}
