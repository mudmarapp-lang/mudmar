<?php

namespace App\Filament\Resources;

use App\Filament\Support\BookingTable;
use App\Models\Booking;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class BookingResource extends BaseResource
{
    protected static ?string $model = Booking::class;

    public static function table(Table $table): Table
    {
        return BookingTable::configure($table)->modifyQueryUsing(fn (Builder $query) => $query->with(['user', 'place', 'slotBooking.resource', 'packageBooking']));
    }

    public static function getPages(): array
    {
        return ['index' => BookingResource\Pages\ManageBooking::route('/')];
    }
}
