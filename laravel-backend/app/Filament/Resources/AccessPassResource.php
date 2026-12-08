<?php

namespace App\Filament\Resources;

use App\Models\AccessPass;

class AccessPassResource extends BaseResource
{
    protected static ?string $model = AccessPass::class;

    public static function getPages(): array
    {
        return ['index' => AccessPassResource\Pages\ManageAccessPass::route('/')];
    }
}
