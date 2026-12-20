<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('assistant_chats', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('thread');
            $table->text('snapshot');
            $table->timestampsTz();
            $table->unique(['user_id', 'thread']);
            $table->index(['user_id', 'updated_at', 'id']);
        });
        Schema::create('assistant_memory', function (Blueprint $table) {
            $table->foreignId('user_id')->primary()->constrained()->cascadeOnDelete();
            $table->text('preferences');
        });
        Schema::create('assistant_alerts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('booking_id')->nullable()->constrained()->cascadeOnDelete();
            $table->string('locale', 5);
            $table->string('fingerprint', 64);
            $table->text('filters')->nullable();
            $table->timestampTz('due_at')->index();
            $table->timestampTz('expires_at')->index();
            $table->unique(['user_id', 'fingerprint']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('assistant_alerts');
        Schema::dropIfExists('assistant_memory');
        Schema::dropIfExists('assistant_chats');
    }
};
