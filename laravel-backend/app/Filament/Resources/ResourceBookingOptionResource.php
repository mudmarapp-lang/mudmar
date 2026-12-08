<?php

namespace App\Filament\Resources;

use App\Models\ResourceBookingOption;

class ResourceBookingOptionResource extends BaseResource
{
    protected static ?string $model = ResourceBookingOption::class;

    public static function getPages(): array
    {
        return ['index' => ResourceBookingOptionResource\Pages\ManageResourceBookingOption::route('/')];
    }
}
