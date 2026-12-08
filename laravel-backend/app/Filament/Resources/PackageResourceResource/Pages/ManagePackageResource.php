<?php

namespace App\Filament\Resources\PackageResourceResource\Pages;

use App\Filament\Resources\PackageResourceResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePackageResource extends ManageRecords
{
    protected static string $resource = PackageResourceResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
