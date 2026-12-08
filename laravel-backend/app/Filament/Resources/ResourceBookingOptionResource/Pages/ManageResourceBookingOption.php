<?php

namespace App\Filament\Resources\ResourceBookingOptionResource\Pages;

use App\Filament\Resources\ResourceBookingOptionResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageResourceBookingOption extends ManageRecords
{
    protected static string $resource = ResourceBookingOptionResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
