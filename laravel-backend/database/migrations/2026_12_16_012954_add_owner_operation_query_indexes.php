<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('slot_bookings', fn (Blueprint $t) => $t->index(['starts_at', 'booking_id'], 'owner_upcoming_slots'));
        Schema::table('payments', fn (Blueprint $t) => $t->index(['booking_id', 'status'], 'owner_booking_payments'));
        Schema::table('refunds', fn (Blueprint $t) => $t->index(['payment_id', 'status'], 'owner_payment_refunds'));
        Schema::table('organization_users', fn (Blueprint $t) => $t->index(['user_id', 'is_active', 'organization_id'], 'owner_active_memberships'));
    }

    public function down(): void
    {
        Schema::table('slot_bookings', fn (Blueprint $t) => $t->dropIndex('owner_upcoming_slots'));
        Schema::table('payments', fn (Blueprint $t) => $t->dropIndex('owner_booking_payments'));
        Schema::table('refunds', fn (Blueprint $t) => $t->dropIndex('owner_payment_refunds'));
        Schema::table('organization_users', fn (Blueprint $t) => $t->dropIndex('owner_active_memberships'));
    }
};
