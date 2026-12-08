<?php

namespace App\Filament\Resources\PlaceResource\RelationManagers;

use App\Filament\Support\BookingTable;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class BookingsRelationManager extends PlaceRelationManager
{
    protected static string $relationship = 'bookings';

    protected static string $labelKey = 'bookings';

    protected static string|\BackedEnum|null $icon = 'heroicon-o-calendar-days';

    public function table(Table $table): Table
    {
        return BookingTable::configure($table, true)->modifyQueryUsing(fn (Builder $query) => $query->with(['user', 'place', 'slotBooking.resource', 'packageBooking']));
    }

    protected function canCreate(): bool
    {
        return false;
    }
}
