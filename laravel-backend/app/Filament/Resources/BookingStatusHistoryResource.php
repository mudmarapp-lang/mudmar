<?php

namespace App\Filament\Resources;

use App\Models\BookingStatusHistory;

class BookingStatusHistoryResource extends BaseResource
{
    protected static ?string $model = BookingStatusHistory::class;

    public static function getPages(): array
    {
        return ['index' => BookingStatusHistoryResource\Pages\ManageBookingStatusHistory::route('/')];
    }
}
