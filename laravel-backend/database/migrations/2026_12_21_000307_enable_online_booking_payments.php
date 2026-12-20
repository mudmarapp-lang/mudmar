<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement('ALTER TABLE bookings DROP CONSTRAINT bookings_confirmation_method_check');
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_confirmation_method_check CHECK (confirmation_method IN ('whatsapp','pay_on_arrival','online'))");
        Schema::table('payments', function (Blueprint $table) {
            $table->string('gateway_mode')->nullable();
            $table->text('checkout_url')->nullable();
            $table->timestampTz('checkout_expires_at')->nullable()->index();
            $table->boolean('needs_review')->default(false);
        });
    }

    public function down(): void
    {
        DB::statement('ALTER TABLE bookings DROP CONSTRAINT bookings_confirmation_method_check');
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_confirmation_method_check CHECK (confirmation_method IN ('whatsapp','pay_on_arrival'))");
        Schema::table('payments', function (Blueprint $table) {
            $table->dropColumn(['gateway_mode', 'checkout_url', 'checkout_expires_at', 'needs_review']);
        });
    }
};
