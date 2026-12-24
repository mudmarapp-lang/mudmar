<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('notification_claims', function (Blueprint $table) {
            $table->string('claim', 160)->primary();
            $table->timestampTz('created_at')->useCurrent();
        });
        DB::statement('CREATE INDEX payment_webhook_unprocessed ON payment_webhook_events (payment_id, created_at) WHERE processed_at IS NULL');
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS payment_webhook_unprocessed');
        Schema::dropIfExists('notification_claims');
    }
};
