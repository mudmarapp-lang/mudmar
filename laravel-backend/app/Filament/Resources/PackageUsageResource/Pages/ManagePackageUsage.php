<?php

namespace App\Filament\Resources\PackageUsageResource\Pages;

use App\Filament\Resources\PackageUsageResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePackageUsage extends ManageRecords
{
    protected static string $resource = PackageUsageResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
