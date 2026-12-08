<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (DB::getDriverName() !== 'pgsql') {
            throw new RuntimeException('Mudmar requires PostgreSQL for reservation integrity.');
        }
        DB::statement('CREATE EXTENSION IF NOT EXISTS btree_gist');
        Schema::table('users', function (Blueprint $t) {
            $t->string('phone')->nullable()->unique();
            $t->boolean('is_admin')->default(false);
            $t->boolean('is_active')->default(true);
        });
        Schema::create('organizations', function (Blueprint $t) {
            $t->id();
            $t->string('name');
            $t->string('slug')->unique();
            $t->string('contact_email')->nullable();
            $t->string('contact_phone')->nullable();
            $t->boolean('is_active')->default(true);
            $t->timestampsTz();
            $t->softDeletesTz();
        });
        Schema::create('organization_users', function (Blueprint $t) {
            $t->id();
            $t->foreignId('organization_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->enum('role', ['owner', 'manager', 'staff'])->default('staff');
            $t->timestampsTz();
            $t->unique(['organization_id', 'user_id']);
        });
        Schema::create('categories', function (Blueprint $t) {
            $t->id();
            $t->string('name');
            $t->string('slug')->unique();
            $t->string('icon')->nullable();
            $t->unsignedInteger('sort_order')->default(0);
            $t->boolean('is_active')->default(true);
            $t->timestampsTz();
        });
        Schema::create('places', function (Blueprint $t) {
            $t->id();
            $t->foreignId('organization_id')->constrained()->restrictOnDelete();
            $t->foreignId('category_id')->constrained()->restrictOnDelete();
            $t->string('name');
            $t->string('slug')->unique();
            $t->text('description')->nullable();
            $t->string('address');
            $t->string('city')->default('الرياض');
            $t->string('district')->nullable();
            $t->decimal('latitude', 10, 7)->nullable();
            $t->decimal('longitude', 10, 7)->nullable();
            $t->string('timezone')->default('Asia/Riyadh');
            $t->string('phone')->nullable();
            $t->string('whatsapp')->nullable();
            $t->enum('booking_type', ['packages', 'slots', 'both'])->default('packages');
            $t->enum('status', ['draft', 'published', 'archived'])->default('draft');
            $t->unsignedInteger('cancellation_notice_hours')->default(12);
            $t->text('cancellation_policy')->nullable();
            $t->timestampsTz();
            $t->softDeletesTz();
        });
        Schema::create('place_images', function (Blueprint $t) {
            $t->id();
            $t->foreignId('place_id')->constrained()->cascadeOnDelete();
            $t->string('path');
            $t->string('alt_text')->nullable();
            $t->boolean('is_cover')->default(false);
            $t->unsignedInteger('sort_order')->default(0);
            $t->timestampsTz();
        });
        Schema::create('amenities', function (Blueprint $t) {
            $t->id();
            $t->string('name');
            $t->string('slug')->unique();
            $t->string('icon')->nullable();
            $t->timestampsTz();
        });
        Schema::create('place_amenities', function (Blueprint $t) {
            $t->id();
            $t->foreignId('place_id')->constrained()->cascadeOnDelete();
            $t->foreignId('amenity_id')->constrained()->cascadeOnDelete();
            $t->unique(['place_id', 'amenity_id']);
        });
        Schema::create('place_opening_hours', function (Blueprint $t) {
            $t->id();
            $t->foreignId('place_id')->constrained()->cascadeOnDelete();
            $t->smallInteger('weekday');
            $t->time('opens_at');
            $t->time('closes_at');
            $t->timestampsTz();
            $t->unique(['place_id', 'weekday', 'opens_at']);
        });
        Schema::create('packages', function (Blueprint $t) {
            $t->id();
            $t->foreignId('place_id')->constrained()->restrictOnDelete();
            $t->string('name');
            $t->text('description')->nullable();
            $t->bigInteger('price_riyal');
            $t->enum('benefit_type', ['period_access', 'session_credits']);
            $t->integer('validity_days');
            $t->integer('session_count')->nullable();
            $t->integer('session_duration_minutes')->nullable();
            $t->boolean('is_active')->default(true);
            $t->timestampsTz();
            $t->softDeletesTz();
            $t->unique(['id', 'place_id']);
        });
        Schema::create('resources', function (Blueprint $t) {
            $t->id();
            $t->foreignId('place_id')->constrained()->restrictOnDelete();
            $t->string('name');
            $t->boolean('is_active')->default(true);
            $t->integer('slot_interval_minutes')->default(30);
            $t->timestampsTz();
            $t->softDeletesTz();
            $t->unique(['id', 'place_id']);
        });
        Schema::create('package_resources', function (Blueprint $t) {
            $t->id();
            $t->foreignId('package_id')->constrained()->cascadeOnDelete();
            $t->foreignId('resource_id')->constrained()->cascadeOnDelete();
            $t->unique(['package_id', 'resource_id']);
        });
        Schema::create('resource_availability_rules', function (Blueprint $t) {
            $t->id();
            $t->foreignId('resource_id')->constrained()->cascadeOnDelete();
            $t->smallInteger('weekday');
            $t->time('starts_at');
            $t->time('ends_at');
            $t->timestampsTz();
            $t->unique(['resource_id', 'weekday', 'starts_at']);
        });
        Schema::create('resource_availability_exceptions', function (Blueprint $t) {
            $t->id();
            $t->foreignId('resource_id')->constrained()->cascadeOnDelete();
            $t->date('date');
            $t->boolean('is_closed')->default(true);
            $t->time('starts_at')->nullable();
            $t->time('ends_at')->nullable();
            $t->string('reason')->nullable();
            $t->timestampsTz();
            $t->unique(['resource_id', 'date']);
        });
        Schema::create('resource_booking_options', function (Blueprint $t) {
            $t->id();
            $t->foreignId('resource_id')->constrained()->cascadeOnDelete();
            $t->integer('duration_minutes');
            $t->boolean('is_active')->default(true);
            $t->timestampsTz();
            $t->unique(['resource_id', 'duration_minutes']);
        });
        Schema::create('resource_price_rules', function (Blueprint $t) {
            $t->id();
            $t->foreignId('resource_id')->constrained()->cascadeOnDelete();
            $t->smallInteger('weekday');
            $t->time('starts_at');
            $t->time('ends_at');
            $t->integer('duration_minutes');
            $t->bigInteger('price_riyal');
            $t->timestampsTz();
        });
        Schema::create('bookings', function (Blueprint $t) {
            $t->id();
            $t->uuid('reference')->unique();
            $t->foreignId('user_id')->constrained()->restrictOnDelete();
            $t->foreignId('place_id')->constrained()->restrictOnDelete();
            $t->enum('type', ['package', 'slot']);
            $t->enum('status', ['pending', 'confirmed', 'completed', 'cancelled', 'expired'])->default('pending');
            $t->bigInteger('subtotal_riyal');
            $t->bigInteger('tax_riyal')->default(0);
            $t->bigInteger('total_riyal');
            $t->char('currency', 3)->default('SAR');
            $t->text('cancellation_policy_snapshot')->nullable();
            $t->unsignedInteger('cancellation_notice_hours_snapshot')->default(12);
            $t->text('notes')->nullable();
            $t->string('idempotency_key', 100);
            $t->timestampTz('cancelled_at')->nullable();
            $t->timestampsTz();
            $t->unique(['user_id', 'idempotency_key']);
            $t->unique(['id', 'place_id']);
            $t->index(['place_id', 'status', 'created_at']);
            $t->index(['user_id', 'created_at']);
        });
        Schema::create('slot_bookings', function (Blueprint $t) {
            $t->id();
            $t->foreignId('booking_id')->unique();
            $t->foreignId('place_id');
            $t->foreignId('resource_id');
            $t->timestampTz('starts_at');
            $t->timestampTz('ends_at');
            $t->timestampTz('hold_expires_at')->nullable();
            $t->boolean('blocks_availability')->default(true);
            $t->timestampsTz();
            $t->foreign(['booking_id', 'place_id'])->references(['id', 'place_id'])->on('bookings')->cascadeOnDelete();
            $t->foreign(['resource_id', 'place_id'])->references(['id', 'place_id'])->on('resources')->restrictOnDelete();
        });
        Schema::create('package_bookings', function (Blueprint $t) {
            $t->id();
            $t->foreignId('booking_id')->unique();
            $t->foreignId('place_id');
            $t->foreignId('package_id');
            $t->string('name_snapshot');
            $t->text('description_snapshot')->nullable();
            $t->enum('benefit_type_snapshot', ['period_access', 'session_credits']);
            $t->integer('validity_days_snapshot');
            $t->integer('session_count_snapshot')->nullable();
            $t->integer('session_duration_minutes_snapshot')->nullable();
            $t->timestampsTz();
            $t->foreign(['booking_id', 'place_id'])->references(['id', 'place_id'])->on('bookings')->cascadeOnDelete();
            $t->foreign(['package_id', 'place_id'])->references(['id', 'place_id'])->on('packages')->restrictOnDelete();
        });
        Schema::create('customer_packages', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->restrictOnDelete();
            $t->foreignId('package_id')->constrained()->restrictOnDelete();
            $t->foreignId('package_booking_id')->unique()->constrained()->restrictOnDelete();
            $t->enum('status', ['active', 'expired', 'cancelled'])->default('active');
            $t->timestampTz('activated_at');
            $t->timestampTz('expires_at');
            $t->integer('remaining_sessions')->nullable();
            $t->timestampsTz();
        });
        Schema::create('package_usage', function (Blueprint $t) {
            $t->id();
            $t->foreignId('customer_package_id')->constrained()->restrictOnDelete();
            $t->foreignId('slot_booking_id')->nullable()->unique()->constrained()->restrictOnDelete();
            $t->integer('sessions_used')->default(1);
            $t->timestampTz('used_at');
            $t->timestampTz('reversed_at')->nullable();
            $t->timestampsTz();
        });
        Schema::create('booking_status_history', function (Blueprint $t) {
            $t->id();
            $t->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $t->foreignId('changed_by')->nullable()->constrained('users')->nullOnDelete();
            $t->string('from_status')->nullable();
            $t->string('to_status');
            $t->text('reason')->nullable();
            $t->timestampsTz();
        });
        Schema::create('payments', function (Blueprint $t) {
            $t->id();
            $t->foreignId('booking_id')->constrained()->restrictOnDelete();
            $t->string('provider');
            $t->string('provider_reference')->nullable();
            $t->enum('status', ['pending', 'paid', 'failed', 'partially_refunded', 'refunded'])->default('pending');
            $t->bigInteger('amount_riyal');
            $t->char('currency', 3)->default('SAR');
            $t->uuid('idempotency_key')->unique();
            $t->timestampTz('paid_at')->nullable();
            $t->timestampsTz();
            $t->unique(['provider', 'provider_reference']);
        });
        Schema::create('refunds', function (Blueprint $t) {
            $t->id();
            $t->foreignId('payment_id')->constrained()->restrictOnDelete();
            $t->bigInteger('amount_riyal');
            $t->enum('status', ['pending', 'succeeded', 'failed'])->default('pending');
            $t->string('provider_reference')->nullable()->unique();
            $t->text('reason')->nullable();
            $t->timestampsTz();
        });
        Schema::create('payment_webhook_events', function (Blueprint $t) {
            $t->id();
            $t->string('provider');
            $t->string('event_id');
            $t->foreignId('payment_id')->nullable()->constrained()->nullOnDelete();
            $t->jsonb('payload');
            $t->timestampTz('processed_at')->nullable();
            $t->timestampsTz();
            $t->unique(['provider', 'event_id']);
        });
        Schema::create('favorites', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('place_id')->constrained()->cascadeOnDelete();
            $t->timestampsTz();
            $t->unique(['user_id', 'place_id']);
        });
        Schema::create('reviews', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->restrictOnDelete();
            $t->foreignId('place_id')->constrained()->restrictOnDelete();
            $t->foreignId('booking_id')->unique()->constrained()->restrictOnDelete();
            $t->smallInteger('rating');
            $t->text('comment');
            $t->enum('status', ['pending', 'published', 'hidden'])->default('pending');
            $t->timestampsTz();
        });
        Schema::create('review_replies', function (Blueprint $t) {
            $t->id();
            $t->foreignId('review_id')->unique()->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->restrictOnDelete();
            $t->text('body');
            $t->timestampsTz();
        });
        Schema::create('access_passes', function (Blueprint $t) {
            $t->id();
            $t->foreignId('booking_id')->nullable()->constrained()->restrictOnDelete();
            $t->foreignId('customer_package_id')->nullable()->constrained()->restrictOnDelete();
            $t->string('token_hash', 64)->unique();
            $t->timestampTz('valid_from');
            $t->timestampTz('valid_until');
            $t->timestampTz('revoked_at')->nullable();
            $t->timestampsTz();
        });
        Schema::create('check_ins', function (Blueprint $t) {
            $t->id();
            $t->foreignId('access_pass_id')->constrained()->restrictOnDelete();
            $t->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete();
            $t->timestampTz('checked_in_at');
            $t->timestampsTz();
        });
        Schema::create('audit_logs', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $t->string('action');
            $t->string('subject_type');
            $t->unsignedBigInteger('subject_id');
            $t->jsonb('changes')->nullable();
            $t->string('ip_address', 45)->nullable();
            $t->timestampTz('created_at')->useCurrent();
            $t->index(['subject_type', 'subject_id']);
        });
        foreach ([
            'place_opening_hours' => 'weekday BETWEEN 0 AND 6 AND opens_at < closes_at',
            'resource_availability_rules' => 'weekday BETWEEN 0 AND 6 AND starts_at < ends_at',
            'resource_availability_exceptions' => 'is_closed OR (starts_at IS NOT NULL AND ends_at IS NOT NULL AND starts_at < ends_at)',
            'resource_booking_options' => 'duration_minutes > 0',
            'resource_price_rules' => 'weekday BETWEEN 0 AND 6 AND starts_at < ends_at AND duration_minutes > 0 AND price_riyal >= 0',
            'resources' => 'slot_interval_minutes > 0',
            'packages' => "price_riyal >= 0 AND validity_days > 0 AND ((benefit_type = 'period_access' AND session_count IS NULL AND session_duration_minutes IS NULL) OR (benefit_type = 'session_credits' AND session_count > 0 AND session_duration_minutes > 0))",
            'bookings' => "subtotal_riyal >= 0 AND tax_riyal >= 0 AND total_riyal = subtotal_riyal + tax_riyal AND currency = 'SAR'",
            'slot_bookings' => 'starts_at < ends_at',
            'customer_packages' => 'expires_at > activated_at AND (remaining_sessions IS NULL OR remaining_sessions >= 0)',
            'package_usage' => 'sessions_used > 0',
            'payments' => "amount_riyal >= 0 AND currency = 'SAR'",
            'refunds' => 'amount_riyal > 0',
            'reviews' => 'rating BETWEEN 1 AND 5',
            'access_passes' => '(booking_id IS NULL) <> (customer_package_id IS NULL) AND valid_until > valid_from',
            'places' => "timezone = 'Asia/Riyadh' AND (latitude IS NULL OR latitude BETWEEN -90 AND 90) AND (longitude IS NULL OR longitude BETWEEN -180 AND 180)",
        ] as $table => $check) {
            DB::statement("ALTER TABLE {$table} ADD CONSTRAINT {$table}_valid CHECK ({$check})");
        }
        DB::statement('CREATE UNIQUE INDEX place_one_cover ON place_images(place_id) WHERE is_cover');
        DB::statement("ALTER TABLE slot_bookings ADD CONSTRAINT no_overlapping_resource_bookings EXCLUDE USING gist (resource_id WITH =, tstzrange(starts_at, ends_at, '[)') WITH &&) WHERE (blocks_availability)");
        DB::statement("ALTER TABLE resource_price_rules ADD CONSTRAINT no_overlapping_price_rules EXCLUDE USING gist (resource_id WITH =, weekday WITH =, duration_minutes WITH =, tsrange(date '2000-01-01' + starts_at, date '2000-01-01' + ends_at, '[)') WITH &&)");
    }

    public function down(): void
    {
        foreach (['audit_logs', 'check_ins', 'access_passes', 'review_replies', 'reviews', 'favorites', 'payment_webhook_events', 'refunds', 'payments', 'booking_status_history', 'package_usage', 'customer_packages', 'package_bookings', 'slot_bookings', 'bookings', 'resource_price_rules', 'resource_booking_options', 'resource_availability_exceptions', 'resource_availability_rules', 'package_resources', 'resources', 'packages', 'place_opening_hours', 'place_amenities', 'amenities', 'place_images', 'places', 'categories', 'organization_users', 'organizations'] as $table) {
            Schema::dropIfExists($table);
        }
        Schema::table('users', fn (Blueprint $t) => $t->dropColumn(['phone', 'is_admin', 'is_active']));
    }
};
