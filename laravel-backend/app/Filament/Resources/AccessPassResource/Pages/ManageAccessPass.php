<?php

namespace App\Filament\Resources\AccessPassResource\Pages;

use App\Filament\Resources\AccessPassResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageAccessPass extends ManageRecords
{
    protected static string $resource = AccessPassResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
