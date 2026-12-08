<?php

namespace App\Filament\Resources\SlotBookingResource\Pages;

use App\Filament\Resources\SlotBookingResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageSlotBooking extends ManageRecords
{
    protected static string $resource = SlotBookingResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
