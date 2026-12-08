<?php

namespace App\Filament\Resources;

use App\Models\CustomerPackage;

class CustomerPackageResource extends BaseResource
{
    protected static ?string $model = CustomerPackage::class;

    public static function getPages(): array
    {
        return ['index' => CustomerPackageResource\Pages\ManageCustomerPackage::route('/')];
    }
}
