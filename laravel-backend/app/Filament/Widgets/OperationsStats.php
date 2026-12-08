<?php

namespace App\Filament\Widgets;

use App\Filament\Resources\BookingResource;
use App\Filament\Resources\PlaceResource;
use App\Filament\Resources\UserResource;
use App\Models\Booking;
use App\Models\Place;
use App\Models\User;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class OperationsStats extends StatsOverviewWidget
{
    protected function getStats(): array
    {
        return [
            Stat::make(__('ux.today'), Booking::whereHas('slotBooking', fn ($q) => $q->whereBetween('starts_at', [now()->startOfDay(), now()->endOfDay()]))->whereIn('status', ['confirmed', 'completed'])->count())->icon('heroicon-o-calendar-days')->url(BookingResource::getUrl()),
            Stat::make(__('ux.pending_requests'), Booking::where('status', 'pending')->where(fn ($q) => $q->where('type', 'package')->orWhereHas('slotBooking', fn ($s) => $s->where('hold_expires_at', '>', now())))->count())->icon('heroicon-o-clock')->color('warning')->url(BookingResource::getUrl()),
            Stat::make(__('ux.published_places'), Place::where('status', 'published')->count())->icon('heroicon-o-map-pin')->url(PlaceResource::getUrl()),
            Stat::make(__('ux.customers'), User::where('is_admin', false)->count())->icon('heroicon-o-users')->url(UserResource::getUrl()),
        ];
    }
}
