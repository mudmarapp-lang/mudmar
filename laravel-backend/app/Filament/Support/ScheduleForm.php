<?php

namespace App\Filament\Support;

use Filament\Forms\Components\CheckboxList;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\TimePicker;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Utilities\Get;

class ScheduleForm
{
    public static function components(): array
    {
        $fields = [
            CheckboxList::make('weekdays')->label(__('ux.weekdays'))->options(__('admin.weekdays'))->columns(4)->required()->columnSpanFull(),
            TimePicker::make('opens_at')->label(__('ux.start'))->seconds(false)->format('H:i')->required(),
            TimePicker::make('closes_at')->label(__('ux.end'))->seconds(false)->format('H:i')->after('opens_at')->required(),
            CheckboxList::make('durations')->label(__('ux.durations'))->options([15 => '١٥ '.__('ux.minutes'), 60 => '٦٠ '.__('ux.minutes'), 90 => '٩٠ '.__('ux.minutes'), 120 => '١٢٠ '.__('ux.minutes')])->columns(2)->live()->required()->columnSpanFull(),
            Toggle::make('evening_prices')->label(__('ux.evening'))->live()->columnSpanFull(),
            TimePicker::make('evening_start')->label(__('ux.evening_start'))->seconds(false)->format('H:i')->visible(fn (Get $get) => (bool) $get('evening_prices'))->required(fn (Get $get) => (bool) $get('evening_prices'))->columnSpanFull(),
        ];
        foreach ([15, 60, 90, 120] as $d) {
            $fields[] = TextInput::make('price_'.$d)->label(__('ux.day_price_'.$d))->integer()->minValue(0)->rules(['regex:/^\d+$/D'])->suffix(__('admin.sar'))->visible(fn (Get $get) => in_array($d, array_map('intval', $get('durations') ?? [])))->required(fn (Get $get) => in_array($d, array_map('intval', $get('durations') ?? [])));
            $fields[] = TextInput::make('evening_price_'.$d)->label(__('ux.evening_price_'.$d))->integer()->minValue(0)->rules(['regex:/^\d+$/D'])->suffix(__('admin.sar'))->visible(fn (Get $get) => (bool) $get('evening_prices') && in_array($d, array_map('intval', $get('durations') ?? [])))->required(fn (Get $get) => (bool) $get('evening_prices') && in_array($d, array_map('intval', $get('durations') ?? [])));
        }

        return $fields;
    }
}
