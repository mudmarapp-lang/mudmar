<?php

namespace App\Filament\Resources;

use App\Models\Refund;

class RefundResource extends BaseResource
{
    protected static ?string $model = Refund::class;

    public static function getPages(): array
    {
        return ['index' => RefundResource\Pages\ManageRefund::route('/')];
    }
}
