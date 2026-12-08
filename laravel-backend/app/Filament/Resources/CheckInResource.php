<?php

namespace App\Filament\Resources;

use App\Models\CheckIn;

class CheckInResource extends BaseResource
{
    protected static ?string $model = CheckIn::class;

    public static function getPages(): array
    {
        return ['index' => CheckInResource\Pages\ManageCheckIn::route('/')];
    }
}
