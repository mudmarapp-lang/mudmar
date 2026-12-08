<?php

namespace App\Filament\Resources;

use App\Models\ResourceAvailabilityException;

class ResourceAvailabilityExceptionResource extends BaseResource
{
    protected static ?string $model = ResourceAvailabilityException::class;

    public static function getPages(): array
    {
        return ['index' => ResourceAvailabilityExceptionResource\Pages\ManageResourceAvailabilityException::route('/')];
    }
}
