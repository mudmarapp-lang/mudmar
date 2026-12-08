<?php

namespace App\Filament\Resources;

use App\Models\PlaceImage;

class PlaceImageResource extends BaseResource
{
    protected static ?string $model = PlaceImage::class;

    public static function getPages(): array
    {
        return ['index' => PlaceImageResource\Pages\ManagePlaceImage::route('/')];
    }
}
