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
        Schema::table('places', function (Blueprint $table) {
            $table->unsignedBigInteger('visit_count')->default(0)->index();
            $table->boolean('is_recommended')->default(false)->index();
        });
        Schema::table('categories', function (Blueprint $table) {
            $table->text('description')->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('places', function (Blueprint $table) {
            $table->dropColumn(['visit_count', 'is_recommended']);
        });
        Schema::table('categories', function (Blueprint $table) {
            $table->dropColumn('description');
        });
    }
};
