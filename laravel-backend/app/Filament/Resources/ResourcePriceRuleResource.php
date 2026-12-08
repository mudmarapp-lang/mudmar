<?php

namespace App\Filament\Resources;

use App\Models\ResourcePriceRule;

class ResourcePriceRuleResource extends BaseResource
{
    protected static ?string $model = ResourcePriceRule::class;

    public static function getPages(): array
    {
        return ['index' => ResourcePriceRuleResource\Pages\ManageResourcePriceRule::route('/')];
    }
}
