<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('wallet_passes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->unique()->constrained()->cascadeOnDelete();
            $table->uuid('serial')->unique();
            $table->text('apple_auth_token');
            $table->boolean('apple_issued')->default(false);
            $table->boolean('google_issued')->default(false);
            $table->string('snapshot_hash', 64)->nullable();
            $table->text('snapshot')->nullable();
            $table->unsignedBigInteger('change_id')->default(0)->index();
            $table->string('apple_synced_hash', 64)->nullable();
            $table->string('google_synced_hash', 64)->nullable();
            $table->timestampTz('last_synced_at')->nullable();
            $table->timestampsTz();
        });
        Schema::create('wallet_change_cursor', function (Blueprint $table) {
            $table->unsignedTinyInteger('id')->primary();
            $table->unsignedBigInteger('value')->default(0);
        });
        DB::table('wallet_change_cursor')->insert(['id' => 1, 'value' => 0]);
        Schema::create('wallet_registrations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('wallet_pass_id')->constrained()->cascadeOnDelete();
            $table->string('device_id', 128)->index();
            $table->text('push_token');
            $table->unique(['wallet_pass_id', 'device_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('wallet_registrations');
        Schema::dropIfExists('wallet_change_cursor');
        Schema::dropIfExists('wallet_passes');
    }
};
