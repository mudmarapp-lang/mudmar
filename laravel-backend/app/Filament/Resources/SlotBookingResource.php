<?php

namespace App\Filament\Resources;

use App\Models\SlotBooking;

class SlotBookingResource extends BaseResource
{
    protected static ?string $model = SlotBooking::class;

    public static function getPages(): array
    {
        return ['index' => SlotBookingResource\Pages\ManageSlotBooking::route('/')];
    }
}
