<?php

namespace App\Filament\Resources;

use App\Models\Organization;

class OrganizationResource extends BaseResource
{
    protected static ?string $model = Organization::class;

    public static function getPages(): array
    {
        return ['index' => OrganizationResource\Pages\ManageOrganization::route('/')];
    }
}
