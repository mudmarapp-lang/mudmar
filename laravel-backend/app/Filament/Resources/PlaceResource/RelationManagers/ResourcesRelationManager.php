<?php

namespace App\Filament\Resources\PlaceResource\RelationManagers;

use App\Filament\Support\ScheduleForm;
use App\Models\Resource;
use App\Services\ResourceScheduleService;
use Filament\Actions\Action;
use Filament\Actions\CreateAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Repeater;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\TimePicker;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Components\Utilities\Get;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

class ResourcesRelationManager extends PlaceRelationManager
{
    protected static string $relationship = 'resources';

    protected static string $labelKey = 'resources';

    protected static string|\BackedEnum|null $icon = 'heroicon-o-calendar-days';

    public static function canViewForRecord(Model $ownerRecord, string $pageClass): bool
    {
        return parent::canViewForRecord($ownerRecord, $pageClass) && in_array($ownerRecord->booking_type, ['slots', 'both']);
    }

    public function form(Schema $schema): Schema
    {
        return $schema->components([
            Section::make(__('ux.resource_details'))->schema([
                TextInput::make('name')->label(__('admin.fields.name'))->required()->maxLength(255),
                Select::make('slot_interval_minutes')->label(__('ux.weekly_interval'))->options([15 => '١٥ '.__('ux.minutes'), 30 => '٣٠ '.__('ux.minutes'), 60 => '٦٠ '.__('ux.minutes')])->default(30)->required(),
                Toggle::make('is_active')->label(__('admin.fields.is_active'))->default(true),
            ])->columns(2),
            Section::make(__('ux.exceptions'))->icon('heroicon-o-calendar')->collapsible()->collapsed()->schema([
                Repeater::make('availabilityExceptions')->label(__('ux.exceptions'))->relationship()->addActionLabel(__('ux.add_exception'))->schema([
                    DatePicker::make('date')->label(__('admin.fields.date'))->required(),
                    Toggle::make('is_closed')->label(__('admin.fields.is_closed'))->default(true)->live(),
                    TimePicker::make('starts_at')->label(__('ux.start'))->seconds(false)->visible(fn (Get $get) => ! $get('is_closed'))->required(fn (Get $get) => ! $get('is_closed')),
                    TimePicker::make('ends_at')->label(__('ux.end'))->seconds(false)->after('starts_at')->visible(fn (Get $get) => ! $get('is_closed'))->required(fn (Get $get) => ! $get('is_closed')),
                    TextInput::make('reason')->label(__('admin.fields.reason'))->maxLength(255)->columnSpanFull(),
                ])->columns(2)->collapsible()->itemLabel(fn (array $state) => $state['date'] ?? __('ux.add_exception'))->defaultItems(0),
            ]),
        ])->columns(1);
    }

    public function table(Table $table): Table
    {
        return $table->columns([
            TextColumn::make('name')->label(__('admin.fields.name'))->searchable(),
            TextColumn::make('days')->label(__('ux.configured_days'))->getStateUsing(fn (Resource $r) => $r->availabilityRules()->distinct()->count('weekday')),
            TextColumn::make('durations')->label(__('ux.durations'))->getStateUsing(fn (Resource $r) => $r->bookingOptions()->where('is_active', true)->pluck('duration_minutes')->implode(' / '))->suffix(' '.__('ux.minutes')),
            TextColumn::make('price')->label(__('ux.starting_price'))->getStateUsing(fn (Resource $r) => $r->priceRules()->min('price_riyal'))->formatStateUsing(fn ($state) => $state === null ? __('ux.not_configured') : number_format((int) $state).' '.__('admin.sar')),
            IconColumn::make('is_active')->label(__('admin.fields.is_active'))->boolean(),
        ])->headerActions([CreateAction::make()->label(__('ux.add_resource'))->icon('heroicon-o-plus')->successNotificationTitle(__('ux.resource_added'))])
            ->recordActions([
                Action::make('schedule')->label(__('ux.schedule'))->icon('heroicon-o-calendar-days')->slideOver()->modalDescription(__('ux.schedule_help'))->modalSubmitActionLabel(__('ux.save'))->schema(ScheduleForm::components())->fillForm(fn (Resource $record) => app(ResourceScheduleService::class)->defaults($record))->action(fn (Resource $record, array $data) => app(ResourceScheduleService::class)->save($record, $data))->successNotificationTitle(__('ux.schedule_saved')),
                EditAction::make()->label(__('ux.resource_details'))->icon('heroicon-o-pencil-square')->slideOver(),
            ]);
    }
}
