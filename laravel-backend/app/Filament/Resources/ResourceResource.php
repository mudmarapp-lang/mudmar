<?php

namespace App\Filament\Resources;

class ResourceResource extends BaseResource
{
    protected static ?string $model = \App\Models\Resource::class;

    public static function getPages(): array
    {
        return ['index' => ResourceResource\Pages\ManageResource::route('/')];
    }
}
