<?php

namespace App\Filament\Resources;

use App\Models\ResourceAvailabilityRule;

class ResourceAvailabilityRuleResource extends BaseResource
{
    protected static ?string $model = ResourceAvailabilityRule::class;

    public static function getPages(): array
    {
        return ['index' => ResourceAvailabilityRuleResource\Pages\ManageResourceAvailabilityRule::route('/')];
    }
}
