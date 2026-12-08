<?php

namespace App\Filament\Resources;

use App\Models\PlaceOpeningHour;

class PlaceOpeningHourResource extends BaseResource
{
    protected static ?string $model = PlaceOpeningHour::class;

    public static function getPages(): array
    {
        return ['index' => PlaceOpeningHourResource\Pages\ManagePlaceOpeningHour::route('/')];
    }
}
