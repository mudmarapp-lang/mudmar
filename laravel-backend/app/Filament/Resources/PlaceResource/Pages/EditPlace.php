<?php

namespace App\Filament\Resources\PlaceResource\Pages;

use App\Filament\Resources\PlaceResource;
use Filament\Resources\Pages\EditRecord;
use Illuminate\Contracts\Support\Htmlable;

class EditPlace extends EditRecord
{
    protected static string $resource = PlaceResource::class;

    public function getTitle(): string|Htmlable
    {
        return $this->record->name;
    }

    public function hasCombinedRelationManagerTabsWithContent(): bool
    {
        return true;
    }

    public function getContentTabLabel(): ?string
    {
        return __('ux.details');
    }

    public function getContentTabIcon(): string
    {
        return 'heroicon-o-map-pin';
    }
}
