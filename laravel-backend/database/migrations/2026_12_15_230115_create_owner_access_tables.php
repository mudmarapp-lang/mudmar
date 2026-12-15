<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('organization_users', function (Blueprint $t): void {
            $t->string('display_name')->nullable();
            $t->string('access_scope')->default('specific');
            $t->boolean('is_active')->default(true);
            $t->unique(['id', 'organization_id'], 'organization_users_id_org_unique');
        });
        Schema::table('places', fn (Blueprint $t) => $t->unique(['id', 'organization_id'], 'places_id_org_unique'));
        Schema::create('organization_roles', function (Blueprint $t): void {
            $t->id();
            $t->foreignId('organization_id')->constrained()->cascadeOnDelete();
            $t->string('name');
            $t->string('system_key')->nullable();
            $t->text('description')->nullable();
            $t->jsonb('permissions');
            $t->timestampsTz();
            $t->unique(['organization_id', 'name']);
            $t->unique(['organization_id', 'system_key']);
            $t->unique(['id', 'organization_id'], 'organization_roles_id_org_unique');
        });
        Schema::create('organization_membership_roles', function (Blueprint $t): void {
            $t->unsignedBigInteger('organization_id');
            $t->unsignedBigInteger('organization_user_id');
            $t->unsignedBigInteger('organization_role_id');
            $t->primary(['organization_user_id', 'organization_role_id'], 'membership_roles_primary');
            $t->foreign(['organization_user_id', 'organization_id'], 'membership_roles_member_fk')->references(['id', 'organization_id'])->on('organization_users')->cascadeOnDelete();
            $t->foreign(['organization_role_id', 'organization_id'], 'membership_roles_role_fk')->references(['id', 'organization_id'])->on('organization_roles')->cascadeOnDelete();
        });
        Schema::create('organization_member_places', function (Blueprint $t): void {
            $t->unsignedBigInteger('organization_id');
            $t->unsignedBigInteger('organization_user_id');
            $t->unsignedBigInteger('place_id');
            $t->primary(['organization_user_id', 'place_id'], 'member_places_primary');
            $t->foreign(['organization_user_id', 'organization_id'], 'member_places_member_fk')->references(['id', 'organization_id'])->on('organization_users')->cascadeOnDelete();
            $t->foreign(['place_id', 'organization_id'], 'member_places_place_fk')->references(['id', 'organization_id'])->on('places')->cascadeOnDelete();
        });
        DB::statement("ALTER TABLE organization_users ADD CONSTRAINT member_access_scope_check CHECK (access_scope IN ('all', 'specific'))");
        $owner = ['places.view', 'places.manage', 'resources.view', 'resources.manage', 'packages.view', 'packages.manage', 'bookings.view', 'bookings.manage', 'payments.view', 'payments.collect', 'reviews.view', 'reviews.manage', 'reports.view', 'checkins.manage', 'users.view', 'users.manage', 'roles.view', 'roles.manage'];
        $manager = array_values(array_diff($owner, ['users.view', 'users.manage', 'roles.view', 'roles.manage']));
        $staff = ['places.view', 'resources.view', 'packages.view', 'bookings.view', 'bookings.manage', 'payments.collect', 'checkins.manage'];
        DB::table('organizations')->orderBy('id')->chunkById(100, function ($organizations) use ($owner, $manager, $staff): void {
            foreach ($organizations as $organization) {
                foreach (['owner' => $owner, 'manager' => $manager, 'staff' => $staff] as $key => $permissions) {
                    $roleId = DB::table('organization_roles')->insertGetId(['organization_id' => $organization->id, 'name' => $key, 'system_key' => $key, 'permissions' => json_encode($permissions), 'created_at' => now(), 'updated_at' => now()]);
                    DB::table('organization_users')->where('organization_id', $organization->id)->where('role', $key)->orderBy('id')->chunkById(100, function ($members) use ($organization, $roleId, $key): void {
                        foreach ($members as $member) {
                            DB::table('organization_membership_roles')->insert(['organization_id' => $organization->id, 'organization_user_id' => $member->id, 'organization_role_id' => $roleId]);
                            if ($key === 'owner') {
                                DB::table('organization_users')->where('id', $member->id)->update(['access_scope' => 'all']);
                            }
                        }
                    });
                }
            }
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_member_places');
        Schema::dropIfExists('organization_membership_roles');
        Schema::dropIfExists('organization_roles');
        DB::statement('ALTER TABLE organization_users DROP CONSTRAINT member_access_scope_check');
        Schema::table('organization_users', function (Blueprint $t): void {
            $t->dropUnique('organization_users_id_org_unique');
            $t->dropColumn(['display_name', 'access_scope', 'is_active']);
        });
        Schema::table('places', fn (Blueprint $t) => $t->dropUnique('places_id_org_unique'));
    }
};
