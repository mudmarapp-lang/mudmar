<?php

namespace Database\Seeders;

use App\Models\Amenity;
use App\Models\Category;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call(CategoryDescriptionsSeeder::class);
        foreach (['gym' => 'أندية رياضية', 'football' => 'ملاعب كرة قدم', 'padel' => 'ملاعب بادل', 'tennis' => 'ملاعب تنس', 'swimming' => 'مسابح', 'other' => 'رياضات أخرى'] as $slug => $name) {
            Category::firstOrCreate(['slug' => $slug], ['name' => $name]);
        }
        foreach (['parking' => 'مواقف', 'showers' => 'دورات مياه واستحمام', 'changing-rooms' => 'غرف تبديل', 'equipment-rental' => 'تأجير أدوات'] as $slug => $name) {
            Amenity::firstOrCreate(['slug' => $slug], ['name' => $name]);
        }
    }
}
