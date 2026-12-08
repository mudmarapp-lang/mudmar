<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategoryDescriptionsSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $categories = [
            'gym' => ['أندية رياضية', 'لياقة، أجهزة وحصص جماعية', 'Sports clubs', 'Fitness, equipment and group classes'],
            'football' => ['ملاعب كرة قدم', 'اختر الملعب واحجز موعدك', 'Football pitches', 'Choose a pitch and book your time'],
            'padel' => ['ملاعب بادل', 'باقات أو حجز بالتاريخ والوقت', 'Padel courts', 'Packages or bookings by date and time'],
            'tennis' => ['ملاعب تنس', 'اختر اليوم والفترة المناسبة', 'Tennis courts', 'Choose your preferred day and time'],
            'swimming' => ['مسابح', 'جلسات سباحة وباقات متنوعة', 'Swimming pools', 'Swimming sessions and a range of packages'],
            'sports-hall' => ['صالات رياضية', 'أنشطة فردية وجماعية', 'Sports halls', 'Individual and group activities'],
            'martial-arts' => ['رياضات قتالية', 'ملاكمة وفنون قتالية', 'Martial arts', 'Boxing and martial arts'],
            'other' => ['رياضات أخرى', 'اكتشف المزيد من الأماكن الرياضية', 'Other sports', 'Discover more sports venues'],
        ];
        foreach ($categories as $slug => [$name, $description, $nameEn, $descriptionEn]) {
            $category = Category::firstOrCreate(['slug' => $slug], ['name' => $name, 'name_en' => $nameEn, 'description_en' => $descriptionEn]);
            if (blank($category->name_en)) {
                $category->name_en = $nameEn;
            }
            if (blank($category->description_en)) {
                $category->description_en = $descriptionEn;
            }
            if (blank($category->description)) {
                $category->description = $description;
            }
            $category->save();
        }
    }
}
