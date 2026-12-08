<?php

namespace App\Filament\Resources;

use App\Models\PackageResource;

class PackageResourceResource extends BaseResource
{
    protected static ?string $model = PackageResource::class;

    public static function getPages(): array
    {
        return ['index' => PackageResourceResource\Pages\ManagePackageResource::route('/')];
    }
}
