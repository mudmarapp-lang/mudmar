<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        DB::table('assistant_alerts')->whereNull('booking_id')->delete();
        Schema::table('assistant_alerts', function (Blueprint $table): void {
            $table->dropColumn('filters');
            $table->index('booking_id');
        });
        DB::statement('ALTER TABLE assistant_alerts ALTER COLUMN booking_id SET NOT NULL');
        DB::statement("CREATE INDEX unreminded_confirmed_bookings ON bookings (id) WHERE status = 'confirmed' AND reminded_at IS NULL");
        DB::statement("CREATE INDEX active_package_expirations ON customer_packages (expires_at, package_booking_id) WHERE status = 'active' AND (remaining_sessions IS NULL OR remaining_sessions > 0)");

        Schema::table('wallet_passes', function (Blueprint $table): void {
            $table->timestampTz('next_refresh_at')->nullable();
        });
        DB::statement('CREATE INDEX wallet_refresh_due ON wallet_passes (next_refresh_at, id) WHERE next_refresh_at IS NOT NULL');
        foreach (['apple', 'google'] as $provider) {
            DB::statement("CREATE INDEX wallet_{$provider}_outstanding ON wallet_passes (id) WHERE {$provider}_issued AND {$provider}_synced_hash IS DISTINCT FROM snapshot_hash");
        }
        // Initialize existing live passes once, including passes near a time boundary.
        DB::statement("UPDATE wallet_passes w SET next_refresh_at = now() FROM bookings b WHERE w.booking_id = b.id AND b.status = 'confirmed' AND (w.apple_issued OR w.google_issued)");
    }

    public function down(): void
    {
        DB::statement('DROP INDEX wallet_apple_outstanding, wallet_google_outstanding, unreminded_confirmed_bookings, active_package_expirations');
        Schema::table('wallet_passes', fn (Blueprint $table) => $table->dropColumn('next_refresh_at'));
        DB::statement('ALTER TABLE assistant_alerts ALTER COLUMN booking_id DROP NOT NULL');
        Schema::table('assistant_alerts', function (Blueprint $table): void {
            $table->dropIndex(['booking_id']);
            $table->text('filters')->nullable();
        });
    }
};
