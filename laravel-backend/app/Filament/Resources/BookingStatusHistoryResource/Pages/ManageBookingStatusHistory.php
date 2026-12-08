<?php

namespace App\Filament\Resources\BookingStatusHistoryResource\Pages;

use App\Filament\Resources\BookingStatusHistoryResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageBookingStatusHistory extends ManageRecords
{
    protected static string $resource = BookingStatusHistoryResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
