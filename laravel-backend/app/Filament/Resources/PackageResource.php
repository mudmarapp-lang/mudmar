<?php

namespace App\Filament\Resources;

use App\Models\Package;

class PackageResource extends BaseResource
{
    protected static ?string $model = Package::class;

    public static function getPages(): array
    {
        return ['index' => PackageResource\Pages\ManagePackage::route('/')];
    }
}
