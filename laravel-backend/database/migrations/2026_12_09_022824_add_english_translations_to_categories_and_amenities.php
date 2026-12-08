<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('categories', function (Blueprint $table) {
            $table->string('name_en')->nullable();
            $table->text('description_en')->nullable();
        });
        Schema::table('amenities', function (Blueprint $table) {
            $table->string('name_en')->nullable();
        });

        foreach ([
            'gym' => ['Sports clubs', 'Fitness, equipment and group classes'],
            'football' => ['Football pitches', 'Choose a pitch and book your time'],
            'padel' => ['Padel courts', 'Packages or bookings by date and time'],
            'tennis' => ['Tennis courts', 'Choose your preferred day and time'],
            'swimming' => ['Swimming pools', 'Swimming sessions and a range of packages'],
            'sports-hall' => ['Sports halls', 'Individual and group activities'],
            'martial-arts' => ['Martial arts', 'Boxing and martial arts'],
            'other' => ['Other sports', 'Discover more sports venues'],
        ] as $slug => [$name, $description]) {
            DB::table('categories')->where('slug', $slug)->update([
                'name_en' => $name,
                'description_en' => $description,
            ]);
        }

        foreach ([
            'pool' => 'Swimming pool',
            'group-classes' => 'Group classes',
            'personal-trainer' => 'Personal trainer',
            'sauna' => 'Sauna',
            'parking' => 'Parking',
            'showers' => 'Showers',
            'lockers' => 'Lockers',
            'cafe' => 'Café',
            'wifi' => 'Wi-Fi',
            'women-section' => "Women's section",
            'men-section' => "Men's section",
            'family-section' => 'Family section',
            'prayer-room' => 'Prayer room',
            'air-conditioning' => 'Air conditioning',
            'elevator' => 'Lift',
            'towels' => 'Towels',
            'nutrition' => 'Nutrition guidance',
            'accessible' => 'Accessibility',
            'changing-rooms' => 'Changing rooms',
            'equipment-rental' => 'Equipment rental',
        ] as $slug => $name) {
            DB::table('amenities')->where('slug', $slug)->update(['name_en' => $name]);
        }
    }

    public function down(): void
    {
        Schema::table('categories', function (Blueprint $table) {
            $table->dropColumn(['name_en', 'description_en']);
        });
        Schema::table('amenities', function (Blueprint $table) {
            $table->dropColumn('name_en');
        });
    }
};
