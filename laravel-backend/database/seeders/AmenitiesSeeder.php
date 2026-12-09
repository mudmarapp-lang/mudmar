<?php

namespace Database\Seeders;

use App\Models\Amenity;
use Illuminate\Database\Seeder;

class AmenitiesSeeder extends Seeder
{
    public function run(): void
    {
        $icons = [
            'pool' => 'heroicon-o-sparkles',
            'group-classes' => 'heroicon-o-user-group',
            'personal-trainer' => 'heroicon-o-user',
            'sauna' => 'heroicon-o-fire',
            'parking' => 'heroicon-o-truck',
            'showers' => 'heroicon-o-cloud',
            'lockers' => 'heroicon-o-lock-closed',
            'cafe' => 'heroicon-o-cake',
            'wifi' => 'heroicon-o-wifi',
            'women-section' => 'heroicon-o-user',
            'men-section' => 'heroicon-o-user',
            'family-section' => 'heroicon-o-users',
            'prayer-room' => 'heroicon-o-moon',
            'air-conditioning' => 'heroicon-o-sun',
            'elevator' => 'heroicon-o-arrows-up-down',
            'towels' => 'heroicon-o-squares-2x2',
            'nutrition' => 'heroicon-o-heart',
            'accessible' => 'heroicon-o-hand-raised',
            'changing-rooms' => 'heroicon-o-arrow-path',
            'equipment-rental' => 'heroicon-o-wrench-screwdriver',
        ];
        $englishNames = [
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
        ];
        foreach ([
            'pool' => 'مسبح', 'group-classes' => 'حصص جماعية', 'personal-trainer' => 'مدرب شخصي',
            'sauna' => 'ساونا', 'parking' => 'مواقف سيارات', 'showers' => 'دش واستحمام',
            'lockers' => 'خزائن أمانات', 'cafe' => 'كافيه', 'wifi' => 'واي فاي',
            'women-section' => 'قسم نسائي', 'men-section' => 'قسم رجالي', 'family-section' => 'قسم عائلي',
            'prayer-room' => 'غرفة صلاة', 'air-conditioning' => 'تكييف', 'elevator' => 'مصعد',
            'towels' => 'مناشف', 'nutrition' => 'إرشاد غذائي', 'accessible' => 'وصول ميسّر',
            'changing-rooms' => 'غرف تبديل', 'equipment-rental' => 'تأجير أدوات',
        ] as $slug => $name) {
            $amenity = Amenity::firstOrCreate(['slug' => $slug], ['name' => $name, 'name_en' => $englishNames[$slug], 'icon' => $icons[$slug]]);
            if (blank($amenity->icon)) {
                $amenity->update(['icon' => $icons[$slug]]);
            }
            if (blank($amenity->name_en)) {
                $amenity->update(['name_en' => $englishNames[$slug]]);
            }
        }
    }
}
