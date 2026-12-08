<?php

namespace App\Filament\Resources\OrganizationUserResource\Pages;

use App\Filament\Resources\OrganizationUserResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageOrganizationUser extends ManageRecords
{
    protected static string $resource = OrganizationUserResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
