<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('bookings', fn (Blueprint $t) => $t->foreignId('created_by_id')->nullable()->constrained('users')->nullOnDelete());
        Schema::create('owner_booking_requests', function (Blueprint $t): void {
            $t->id();
            $t->foreignId('user_id')->constrained()->restrictOnDelete();
            $t->foreignId('place_id')->constrained()->restrictOnDelete();
            $t->foreignId('resource_id')->nullable()->constrained()->restrictOnDelete();
            $t->foreignId('package_id')->nullable()->constrained()->restrictOnDelete();
            $t->string('type', 12);
            $t->timestampTz('starts_at')->nullable();
            $t->unsignedInteger('duration_minutes')->nullable();
            $t->bigInteger('quoted_price_riyal');
            $t->text('notes')->nullable();
            $t->uuid('idempotency_key');
            $t->string('payload_hash', 64);
            $t->string('status', 12)->default('pending');
            $t->timestampTz('expires_at');
            $t->foreignId('booking_id')->nullable()->unique()->constrained()->restrictOnDelete();
            $t->foreignId('decided_by')->nullable()->constrained('users')->nullOnDelete();
            $t->timestampTz('decided_at')->nullable();
            $t->text('rejection_reason')->nullable();
            $t->timestampsTz();
            $t->unique(['user_id', 'idempotency_key']);
            $t->index(['place_id', 'status', 'expires_at', 'id']);
            $t->foreign(['resource_id', 'place_id'])->references(['id', 'place_id'])->on('resources')->restrictOnDelete();
            $t->foreign(['package_id', 'place_id'])->references(['id', 'place_id'])->on('packages')->restrictOnDelete();
            $t->foreign(['booking_id', 'place_id'])->references(['id', 'place_id'])->on('bookings')->restrictOnDelete();
        });
        DB::statement("ALTER TABLE owner_booking_requests ADD CONSTRAINT owner_request_shape CHECK (quoted_price_riyal >= 0 AND ((type = 'slot' AND resource_id IS NOT NULL AND package_id IS NULL AND starts_at IS NOT NULL AND duration_minutes IS NOT NULL AND duration_minutes BETWEEN 1 AND 1440) OR (type = 'package' AND package_id IS NOT NULL AND resource_id IS NULL AND starts_at IS NULL AND duration_minutes IS NULL)))");
        DB::statement("ALTER TABLE owner_booking_requests ADD CONSTRAINT owner_request_decision CHECK ((status = 'pending' AND booking_id IS NULL AND decided_at IS NULL) OR (status = 'accepted' AND booking_id IS NOT NULL AND decided_at IS NOT NULL) OR (status = 'rejected' AND booking_id IS NULL AND decided_at IS NOT NULL AND rejection_reason IS NOT NULL))");
        Schema::create('owner_booking_commands', function (Blueprint $t): void {
            $t->id();
            $t->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            $t->uuid('idempotency_key');
            $t->string('payload_hash', 64);
            $t->foreignId('booking_id')->constrained()->restrictOnDelete();
            $t->timestampsTz();
            $t->unique(['actor_id', 'idempotency_key']);
        });
        Schema::table('check_ins', function (Blueprint $t): void {
            $t->uuid('idempotency_key')->nullable()->unique();
            $t->string('admission_key')->nullable()->unique();
        });
        Schema::table('package_usage', fn (Blueprint $t) => $t->foreignId('check_in_id')->nullable()->unique()->constrained('check_ins')->restrictOnDelete());
    }

    public function down(): void
    {
        Schema::table('package_usage', fn (Blueprint $t) => $t->dropConstrainedForeignId('check_in_id'));
        Schema::table('check_ins', function (Blueprint $t): void {
            $t->dropColumn(['idempotency_key', 'admission_key']);
        });
        Schema::dropIfExists('owner_booking_commands');
        Schema::dropIfExists('owner_booking_requests');
        Schema::table('bookings', fn (Blueprint $t) => $t->dropConstrainedForeignId('created_by_id'));
    }
};
