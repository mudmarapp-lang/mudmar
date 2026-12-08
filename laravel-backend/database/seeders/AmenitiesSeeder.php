<?php

namespace Database\Seeders;

use App\Models\Amenity;
use Illuminate\Database\Seeder;

class AmenitiesSeeder extends Seeder
{
    public function run(): void
    {
        foreach ([
            'pool' => 'مسبح', 'group-classes' => 'حصص جماعية', 'personal-trainer' => 'مدرب شخصي',
            'sauna' => 'ساونا', 'parking' => 'مواقف سيارات', 'showers' => 'دش واستحمام',
            'lockers' => 'خزائن أمانات', 'cafe' => 'كافيه', 'wifi' => 'واي فاي',
            'women-section' => 'قسم نسائي', 'men-section' => 'قسم رجالي', 'family-section' => 'قسم عائلي',
            'prayer-room' => 'غرفة صلاة', 'air-conditioning' => 'تكييف', 'elevator' => 'مصعد',
            'towels' => 'مناشف', 'nutrition' => 'إرشاد غذائي', 'accessible' => 'وصول ميسّر',
            'changing-rooms' => 'غرف تبديل', 'equipment-rental' => 'تأجير أدوات',
        ] as $slug => $name) {
            Amenity::firstOrCreate(['slug' => $slug], ['name' => $name]);
        }
    }
}
