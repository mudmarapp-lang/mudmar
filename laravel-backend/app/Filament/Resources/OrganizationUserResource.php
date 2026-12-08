<?php

namespace App\Filament\Resources;

use App\Models\OrganizationUser;

class OrganizationUserResource extends BaseResource
{
    protected static ?string $model = OrganizationUser::class;

    public static function getPages(): array
    {
        return ['index' => OrganizationUserResource\Pages\ManageOrganizationUser::route('/')];
    }
}
