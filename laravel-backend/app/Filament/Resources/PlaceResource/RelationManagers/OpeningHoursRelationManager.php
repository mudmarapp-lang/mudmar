<?php

namespace App\Filament\Resources\PlaceResource\RelationManagers;

use Filament\Actions\CreateAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TimePicker;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class OpeningHoursRelationManager extends PlaceRelationManager
{
    protected static string $relationship = 'openingHours';

    protected static string $labelKey = 'hours';

    protected static string|\BackedEnum|null $icon = 'heroicon-o-clock';

    public function form(Schema $schema): Schema
    {
        return $schema->components([Select::make('weekday')->label(__('admin.fields.weekday'))->options(__('admin.weekdays'))->required(), TimePicker::make('opens_at')->label(__('admin.fields.opens_at'))->seconds(false)->required(), TimePicker::make('closes_at')->label(__('admin.fields.closes_at'))->seconds(false)->after('opens_at')->required()])->columns(3);
    }

    public function table(Table $table): Table
    {
        return $table->description(__('ux.hours_help'))->columns([TextColumn::make('weekday')->label(__('admin.fields.weekday'))->formatStateUsing(fn ($state) => __('admin.weekdays.'.$state)), TextColumn::make('opens_at')->label(__('admin.fields.opens_at'))->formatStateUsing(fn ($state) => substr($state, 0, 5)), TextColumn::make('closes_at')->label(__('admin.fields.closes_at'))->formatStateUsing(fn ($state) => substr($state, 0, 5))])->defaultSort('weekday')->headerActions([CreateAction::make()->label(__('ux.add_hours'))->icon('heroicon-o-plus')])->recordActions([EditAction::make(), DeleteAction::make()]);
    }
}
