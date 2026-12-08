<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DemoSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([FigmaDemoSeeder::class, MadinahDemoSeeder::class]);
    }
}
