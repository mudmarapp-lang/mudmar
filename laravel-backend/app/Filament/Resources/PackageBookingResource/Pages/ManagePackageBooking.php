<?php

namespace App\Filament\Resources\PackageBookingResource\Pages;

use App\Filament\Resources\PackageBookingResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePackageBooking extends ManageRecords
{
    protected static string $resource = PackageBookingResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
