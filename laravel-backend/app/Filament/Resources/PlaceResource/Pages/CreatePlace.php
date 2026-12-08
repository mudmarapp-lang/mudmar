<?php

namespace App\Filament\Resources\PlaceResource\Pages;

use App\Filament\Resources\PlaceResource;
use Filament\Resources\Pages\CreateRecord;
use Filament\Resources\Pages\CreateRecord\Concerns\HasWizard;
use Filament\Schemas\Components\Wizard\Step;
use Illuminate\Support\Str;

class CreatePlace extends CreateRecord
{
    use HasWizard;

    protected static string $resource = PlaceResource::class;

    public function getSteps(): array
    {
        return [
            Step::make(__('ux.basic'))->icon('heroicon-o-map-pin')->schema(PlaceResource::basicFields())->columns(2),
            Step::make(__('ux.location_contact'))->icon('heroicon-o-map')->schema(PlaceResource::locationFields())->columns(2),
            Step::make(__('ux.booking_setup'))->icon('heroicon-o-calendar-days')->description(__('ux.after_create'))->schema(PlaceResource::bookingFields())->columns(2),
        ];
    }

    protected function mutateFormDataBeforeCreate(array $data): array
    {
        $data['slug'] = 'place-'.Str::lower(Str::random(16));
        $data['timezone'] = 'Asia/Riyadh';

        return $data;
    }

    protected function getRedirectUrl(): string
    {
        return PlaceResource::getUrl('edit', ['record' => $this->record]);
    }
}
