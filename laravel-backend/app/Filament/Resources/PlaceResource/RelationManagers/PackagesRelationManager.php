<?php

namespace App\Filament\Resources\PlaceResource\RelationManagers;

use Filament\Actions\CreateAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Utilities\Get;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

class PackagesRelationManager extends PlaceRelationManager
{
    protected static string $relationship = 'packages';

    protected static string $labelKey = 'packages';

    protected static string|\BackedEnum|null $icon = 'heroicon-o-ticket';

    public static function canViewForRecord(Model $ownerRecord, string $pageClass): bool
    {
        return parent::canViewForRecord($ownerRecord, $pageClass) && in_array($ownerRecord->booking_type, ['packages', 'both']);
    }

    public function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('name')->label(__('admin.fields.name'))->required()->maxLength(255),
            TextInput::make('price_riyal')->label(__('admin.fields.price_riyal'))->integer()->minValue(0)->rules(['regex:/^\d+$/D'])->suffix(__('admin.sar'))->required(),
            Select::make('benefit_type')->label(__('admin.fields.benefit_type'))->options(['period_access' => __('admin.values.period_access'), 'session_credits' => __('admin.values.session_credits')])->default('period_access')->live()->required(),
            TextInput::make('validity_days')->label(__('admin.fields.validity_days'))->integer()->minValue(1)->default(30)->required(),
            TextInput::make('session_count')->label(__('admin.fields.session_count'))->integer()->minValue(1)->visible(fn (Get $get) => $get('benefit_type') === 'session_credits')->required(fn (Get $get) => $get('benefit_type') === 'session_credits'),
            TextInput::make('session_duration_minutes')->label(__('admin.fields.session_duration_minutes'))->integer()->minValue(1)->default(60)->visible(fn (Get $get) => $get('benefit_type') === 'session_credits')->required(fn (Get $get) => $get('benefit_type') === 'session_credits'),
            Select::make('resources')->label(__('ux.eligible_resources'))->relationship('resources', 'name', fn (Builder $query) => $query->where('place_id', $this->ownerRecord->id))->multiple()->preload()->visible(fn (Get $get) => $get('benefit_type') === 'session_credits')->helperText(__('ux.all_resources_hint')),
            Toggle::make('is_active')->label(__('admin.fields.is_active'))->default(true),
            Textarea::make('description')->label(__('admin.fields.description'))->rows(3)->columnSpanFull(),
        ])->columns(2);
    }

    private function normalize(array $data): array
    {
        if ($data['benefit_type'] === 'period_access') {
            $data['session_count'] = null;
            $data['session_duration_minutes'] = null;
        }

        return $data;
    }

    public function table(Table $table): Table
    {
        return $table->description(__('ux.package_hint'))->columns([
            TextColumn::make('name')->label(__('admin.fields.name'))->searchable(),
            TextColumn::make('price_riyal')->label(__('admin.fields.price_riyal'))->formatStateUsing(fn ($state) => number_format((int) $state).' '.__('admin.sar')),
            TextColumn::make('benefit_type')->label(__('admin.fields.benefit_type'))->formatStateUsing(fn ($state) => __('admin.values.'.$state))->badge(),
            TextColumn::make('validity_days')->label(__('admin.fields.validity_days'))->suffix(' '.__('ux.days')),
            IconColumn::make('is_active')->label(__('admin.fields.is_active'))->boolean(),
        ])->headerActions([CreateAction::make()->label(__('ux.add_package'))->icon('heroicon-o-plus')->mutateDataUsing(fn (array $data) => $this->normalize($data))])
            ->recordActions([EditAction::make()->slideOver()->mutateDataUsing(fn (array $data) => $this->normalize($data))]);
    }
}
