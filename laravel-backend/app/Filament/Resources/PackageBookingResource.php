<?php

namespace App\Filament\Resources;

use App\Models\PackageBooking;

class PackageBookingResource extends BaseResource
{
    protected static ?string $model = PackageBooking::class;

    public static function getPages(): array
    {
        return ['index' => PackageBookingResource\Pages\ManagePackageBooking::route('/')];
    }
}
