<?php

namespace App\Filament\Resources\PlaceResource\RelationManagers;

use Filament\Actions\CreateAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

class ImagesRelationManager extends PlaceRelationManager
{
    protected static string $relationship = 'images';

    protected static string $labelKey = 'photos';

    protected static string|\BackedEnum|null $icon = 'heroicon-o-photo';

    public function form(Schema $schema): Schema
    {
        return $schema->components([
            FileUpload::make('path')->label(__('ux.photos'))->image()->disk('public')->directory('places')->visibility('public')->acceptedFileTypes(['image/jpeg', 'image/png', 'image/webp'])->maxSize(10240)->required()->columnSpanFull(),
            TextInput::make('alt_text')->label(__('admin.fields.alt_text'))->maxLength(255),
            Toggle::make('is_cover')->label(__('ux.cover'))->default(false),
        ]);
    }

    private function prepareCover(array $data, ?Model $record = null): array
    {
        if ($data['is_cover'] ?? false) {
            $this->ownerRecord->images()->when($record, fn ($q) => $q->whereKeyNot($record->getKey()))->update(['is_cover' => false]);
        }

        return $data;
    }

    public function table(Table $table): Table
    {
        return $table->columns([ImageColumn::make('path')->disk('public')->label(__('ux.photos')), TextColumn::make('alt_text')->label(__('admin.fields.alt_text')), IconColumn::make('is_cover')->label(__('ux.cover'))->boolean()])
            ->reorderable('sort_order')->defaultSort('sort_order')
            ->headerActions([CreateAction::make()->label(__('ux.add_photo'))->icon('heroicon-o-plus')->mutateDataUsing(fn (array $data) => $this->prepareCover($data) + ['sort_order' => ($this->ownerRecord->images()->max('sort_order') ?? 0) + 1])])
            ->recordActions([EditAction::make()->mutateDataUsing(fn (array $data, Model $record) => $this->prepareCover($data, $record)), DeleteAction::make()]);
    }
}
