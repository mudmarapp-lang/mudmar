<?php

namespace App\Filament\Resources\ResourceAvailabilityRuleResource\Pages;

use App\Filament\Resources\ResourceAvailabilityRuleResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageResourceAvailabilityRule extends ManageRecords
{
    protected static string $resource = ResourceAvailabilityRuleResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
