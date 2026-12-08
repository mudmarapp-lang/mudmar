<?php

namespace App\Filament\Resources;

use App\Models\Amenity;

class AmenityResource extends BaseResource
{
    protected static ?string $model = Amenity::class;

    public static function getPages(): array
    {
        return ['index' => AmenityResource\Pages\ManageAmenity::route('/')];
    }
}
