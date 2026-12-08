<?php

namespace App\Filament\Resources\PlaceAmenityResource\Pages;

use App\Filament\Resources\PlaceAmenityResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePlaceAmenity extends ManageRecords
{
    protected static string $resource = PlaceAmenityResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
