<?php

namespace App\Filament\Resources\ResourceAvailabilityExceptionResource\Pages;

use App\Filament\Resources\ResourceAvailabilityExceptionResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageResourceAvailabilityException extends ManageRecords
{
    protected static string $resource = ResourceAvailabilityExceptionResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
