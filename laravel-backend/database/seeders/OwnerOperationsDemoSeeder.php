<?php

namespace Database\Seeders;

use App\Models\Package;
use App\Models\User;
use App\Services\OwnerOperationsService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class OwnerOperationsDemoSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment('local')) {
            return;
        }
        $package = Package::where('is_active', true)->whereHas('place', fn ($q) => $q->where('status', 'published')->whereHas('organization', fn ($o) => $o->where('is_active', true)))->orderBy('id')->first();
        if (! $package) {
            return;
        }
        $customer = User::firstOrCreate(['email' => 'owner.request-demo@mudmar.test'], ['name' => 'عميل تجريبي', 'password' => Str::random(64)]);
        app(OwnerOperationsService::class)->requestBooking($customer, $package->place, ['type' => 'package', 'package_id' => $package->id, 'idempotency_key' => '8668f762-4cc2-4af7-a986-f6618b14ae52']);
    }
}
