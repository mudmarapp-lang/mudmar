<?php

namespace App\Filament\Resources;

use App\Models\PackageUsage;

class PackageUsageResource extends BaseResource
{
    protected static ?string $model = PackageUsage::class;

    public static function getPages(): array
    {
        return ['index' => PackageUsageResource\Pages\ManagePackageUsage::route('/')];
    }
}
