<?php

namespace App\Filament\Resources;

use App\Models\PlaceAmenity;

class PlaceAmenityResource extends BaseResource
{
    protected static ?string $model = PlaceAmenity::class;

    public static function getPages(): array
    {
        return ['index' => PlaceAmenityResource\Pages\ManagePlaceAmenity::route('/')];
    }
}
