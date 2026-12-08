<?php

namespace App\Filament\Resources\PlaceImageResource\Pages;

use App\Filament\Resources\PlaceImageResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePlaceImage extends ManageRecords
{
    protected static string $resource = PlaceImageResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
