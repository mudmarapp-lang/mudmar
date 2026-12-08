<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('places', function (Blueprint $table) {
            $table->enum('section', ['men', 'women', 'both'])->default('both')->index();
        });
        foreach (['men', 'women'] as $section) {
            $other = $section === 'men' ? 'women' : 'men';
            DB::table('places')->whereIn('id', function ($query) use ($section) {
                $query->select('place_amenities.place_id')->from('place_amenities')
                    ->join('amenities', 'amenities.id', '=', 'place_amenities.amenity_id')
                    ->where('amenities.slug', $section.'-section');
            })->whereNotIn('id', function ($query) use ($other) {
                $query->select('place_amenities.place_id')->from('place_amenities')
                    ->join('amenities', 'amenities.id', '=', 'place_amenities.amenity_id')
                    ->where('amenities.slug', $other.'-section');
            })->update(['section' => $section]);
        }
    }

    public function down(): void
    {
        Schema::table('places', function (Blueprint $table) {
            $table->dropColumn('section');
        });
    }
};
