<?php

namespace App\Filament\Resources\ResourcePriceRuleResource\Pages;

use App\Filament\Resources\ResourcePriceRuleResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageResourcePriceRule extends ManageRecords
{
    protected static string $resource = ResourcePriceRuleResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
