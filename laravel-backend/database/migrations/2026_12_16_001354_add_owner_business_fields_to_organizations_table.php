<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('organizations', function (Blueprint $table): void {
            $table->jsonb('billing_profile')->nullable();
            $table->foreignId('created_by_id')->nullable()->constrained('users')->nullOnDelete();
            $table->uuid('creation_key')->nullable();
            $table->char('creation_payload_hash', 64)->nullable();
            $table->unique(['created_by_id', 'creation_key']);
        });
        Schema::table('places', fn (Blueprint $table) => $table->unsignedInteger('content_version')->default(1));
    }

    public function down(): void
    {
        Schema::table('places', fn (Blueprint $table) => $table->dropColumn('content_version'));
        Schema::table('organizations', function (Blueprint $table): void {
            $table->dropUnique(['created_by_id', 'creation_key']);
            $table->dropConstrainedForeignId('created_by_id');
            $table->dropColumn(['billing_profile', 'creation_key', 'creation_payload_hash']);
        });
    }
};
