<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('store_reviewers', function (Blueprint $table) {
            $table->foreignId('user_id')->primary()->constrained()->restrictOnDelete();
            $table->string('phone', 10)->unique();
            $table->string('store')->unique();
            $table->string('code_hash');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('store_reviewers');
    }
};
