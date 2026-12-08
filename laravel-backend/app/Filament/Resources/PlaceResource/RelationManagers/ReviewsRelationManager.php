<?php

namespace App\Filament\Resources\PlaceResource\RelationManagers;

use App\Models\Review;
use Filament\Actions\Action;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class ReviewsRelationManager extends PlaceRelationManager
{
    protected static string $relationship = 'reviews';

    protected static string $labelKey = 'reviews';

    protected static string|\BackedEnum|null $icon = 'heroicon-o-star';

    protected function canCreate(): bool
    {
        return false;
    }

    public function table(Table $table): Table
    {
        return $table->columns([TextColumn::make('user.name')->label(__('ux.customer')), TextColumn::make('rating')->label(__('admin.fields.rating'))->icon('heroicon-o-star'), TextColumn::make('comment')->label(__('admin.fields.comment'))->wrap(), TextColumn::make('status')->label(__('ux.status'))->badge()->formatStateUsing(fn ($state) => __('admin.values.'.$state))])->recordActions([
            Action::make('publish')->label(__('ux.review_publish'))->icon('heroicon-o-eye')->visible(fn (Review $r) => $r->status !== 'published')->action(fn (Review $record) => $record->update(['status' => 'published'])),
            Action::make('hide')->label(__('ux.review_hide'))->icon('heroicon-o-eye-slash')->visible(fn (Review $r) => $r->status === 'published')->action(fn (Review $record) => $record->update(['status' => 'hidden'])),
        ]);
    }
}
