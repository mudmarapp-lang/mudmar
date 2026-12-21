<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('bookings', function (Blueprint $table) {
            $table->timestampTz('pending_expires_at')->nullable()->index();
            $table->string('contact_channel', 20)->nullable();
        });
        DB::statement("UPDATE bookings SET pending_expires_at = created_at + CASE WHEN confirmation_method = 'online' THEN interval '15 minutes' ELSE interval '1 day' END, contact_channel = CASE WHEN confirmation_method = 'whatsapp' THEN 'whatsapp' END");
        DB::statement('UPDATE bookings b SET pending_expires_at = s.hold_expires_at FROM slot_bookings s WHERE s.booking_id = b.id');
        DB::statement("UPDATE bookings b SET pending_expires_at = GREATEST(b.pending_expires_at, p.deadline) FROM (SELECT booking_id, MAX(checkout_expires_at + interval '3 minutes') AS deadline FROM payments WHERE gateway_mode IS NOT NULL AND status = 'pending' GROUP BY booking_id) p WHERE p.booking_id = b.id AND b.type = 'package'");
        DB::statement('ALTER TABLE access_passes DROP CONSTRAINT access_passes_valid');
        DB::statement('UPDATE access_passes a SET booking_id = p.booking_id FROM customer_packages c JOIN package_bookings p ON p.id = c.package_booking_id WHERE a.customer_package_id = c.id');
        DB::statement('ALTER TABLE access_passes ADD CONSTRAINT access_passes_valid CHECK (booking_id IS NOT NULL AND valid_until > valid_from)');
        DB::statement('CREATE UNIQUE INDEX access_pass_booking ON access_passes (booking_id)');
        DB::statement('ALTER TABLE payments ADD COLUMN review_after timestamptz');
    }

    public function down(): void
    {
        DB::statement('DROP INDEX access_pass_booking');
        DB::statement('ALTER TABLE access_passes DROP CONSTRAINT access_passes_valid');
        DB::statement('UPDATE access_passes SET booking_id = NULL WHERE customer_package_id IS NOT NULL');
        DB::statement('ALTER TABLE access_passes ADD CONSTRAINT access_passes_valid CHECK ((booking_id IS NULL) <> (customer_package_id IS NULL) AND valid_until > valid_from)');
        Schema::table('payments', fn (Blueprint $table) => $table->dropColumn('review_after'));
        Schema::table('bookings', fn (Blueprint $table) => $table->dropColumn(['pending_expires_at', 'contact_channel']));
    }
};
