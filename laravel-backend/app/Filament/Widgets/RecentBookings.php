<?php

namespace App\Filament\Widgets;

use App\Filament\Support\BookingTable;
use App\Models\Booking;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class RecentBookings extends TableWidget
{
    protected int|string|array $columnSpan = 'full';

    public function table(Table $table): Table
    {
        return BookingTable::configure($table)->heading(__('ux.recent_bookings'))->query(Booking::query()->with(['user', 'place', 'slotBooking.resource', 'packageBooking'])->latest()->limit(8))->paginated(false);
    }
}
