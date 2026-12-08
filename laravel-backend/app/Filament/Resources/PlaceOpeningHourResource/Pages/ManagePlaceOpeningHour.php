<?php

namespace App\Filament\Resources\PlaceOpeningHourResource\Pages;

use App\Filament\Resources\PlaceOpeningHourResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePlaceOpeningHour extends ManageRecords
{
    protected static string $resource = PlaceOpeningHourResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
