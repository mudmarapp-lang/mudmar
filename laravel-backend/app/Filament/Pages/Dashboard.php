<?php

namespace App\Filament\Pages;

use App\Filament\Resources\BookingResource;
use App\Filament\Resources\PlaceResource;
use App\Filament\Widgets\OperationsStats;
use App\Filament\Widgets\RecentBookings;
use Filament\Actions\Action;

class Dashboard extends \Filament\Pages\Dashboard
{
    public function getWidgets(): array
    {
        return [OperationsStats::class, RecentBookings::class];
    }

    protected function getHeaderActions(): array
    {
        return [Action::make('newPlace')->label(__('ux.new_place'))->icon('heroicon-o-plus')->url(PlaceResource::getUrl('create')), Action::make('bookings')->label(__('ux.review_bookings'))->icon('heroicon-o-calendar-days')->color('gray')->url(BookingResource::getUrl())];
    }
}
