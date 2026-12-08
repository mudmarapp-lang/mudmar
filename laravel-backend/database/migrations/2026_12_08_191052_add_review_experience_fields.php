<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('reviews', function (Blueprint $table) {
            $table->string('title', 120)->nullable();
            $table->jsonb('rating_dimensions')->nullable();
            $table->date('visit_date')->nullable();
            $table->string('visit_type', 20)->nullable();
        });
        Schema::create('review_reports', function (Blueprint $table) {
            $table->id();
            $table->foreignId('review_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('reason', 30);
            $table->text('details')->nullable();
            $table->timestampsTz();
            $table->unique(['review_id', 'user_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('review_reports');
        Schema::table('reviews', fn (Blueprint $table) => $table->dropColumn(['title', 'rating_dimensions', 'visit_date', 'visit_type']));
    }
};
