<?php

namespace App\Filament\Resources\PlaceResource\RelationManagers;

use Filament\Resources\RelationManagers\RelationManager;
use Illuminate\Database\Eloquent\Model;

abstract class PlaceRelationManager extends RelationManager
{
    protected static string $labelKey;

    public static function getTitle(Model $ownerRecord, string $pageClass): string
    {
        return __('ux.'.static::$labelKey);
    }

    public static function canViewForRecord(Model $ownerRecord, string $pageClass): bool
    {
        return (bool) (auth()->user()?->is_admin && auth()->user()?->is_active);
    }

    protected function canCreate(): bool
    {
        return static::canViewForRecord($this->ownerRecord, $this->pageClass);
    }

    protected function canEdit(Model $record): bool
    {
        return static::canViewForRecord($this->ownerRecord, $this->pageClass);
    }

    protected function canDelete(Model $record): bool
    {
        return in_array(class_basename($record), ['PlaceImage', 'PlaceOpeningHour']) && $this->canEdit($record);
    }
}
