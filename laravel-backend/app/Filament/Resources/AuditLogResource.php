<?php

namespace App\Filament\Resources;

use App\Models\AuditLog;

class AuditLogResource extends BaseResource
{
    protected static ?string $model = AuditLog::class;

    public static function getPages(): array
    {
        return ['index' => AuditLogResource\Pages\ManageAuditLog::route('/')];
    }
}
