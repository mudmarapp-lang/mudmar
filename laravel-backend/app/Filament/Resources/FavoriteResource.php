<?php

namespace App\Filament\Resources;

use App\Models\Favorite;

class FavoriteResource extends BaseResource
{
    protected static ?string $model = Favorite::class;

    public static function getPages(): array
    {
        return ['index' => FavoriteResource\Pages\ManageFavorite::route('/')];
    }
}
