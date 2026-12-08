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
            'gym' => ['أندية رياضية', 'لياقة، أجهزة وحصص جماعية'],
            'football' => ['ملاعب كرة قدم', 'اختر الملعب واحجز موعدك'],
            'padel' => ['ملاعب بادل', 'باقات أو حجز بالتاريخ والوقت'],
            'tennis' => ['ملاعب تنس', 'اختر اليوم والفترة المناسبة'],
            'swimming' => ['مسابح', 'جلسات سباحة وباقات متنوعة'],
            'sports-hall' => ['صالات رياضية', 'أنشطة فردية وجماعية'],
            'martial-arts' => ['رياضات قتالية', 'ملاكمة وفنون قتالية'],
            'other' => ['رياضات أخرى', 'اكتشف المزيد من الأماكن الرياضية'],
        ];
        foreach ($categories as $slug => [$name, $description]) {
            $category = Category::firstOrCreate(['slug' => $slug], ['name' => $name]);
            if (blank($category->description)) {
                $category->update(['description' => $description]);
            }
        }
    }
}
