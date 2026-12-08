<?php

namespace App\Filament\Resources;

use App\Models\Review;
use Filament\Actions\Action;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class ReviewResource extends BaseResource
{
    protected static ?string $model = Review::class;

    public static function table(Table $table): Table
    {
        return $table->modifyQueryUsing(fn (Builder $query) => $query->with(['user', 'place']))->columns([
            TextColumn::make('user.name')->label(__('ux.customer'))->searchable(), TextColumn::make('place.name')->label(__('admin.fields.place_id'))->searchable(), TextColumn::make('rating')->label(__('admin.fields.rating'))->icon('heroicon-o-star')->sortable(), TextColumn::make('comment')->label(__('admin.fields.comment'))->wrap()->limit(180), TextColumn::make('status')->label(__('ux.status'))->badge()->formatStateUsing(fn ($state) => __('admin.values.'.$state)),
        ])->recordActions([
            Action::make('publish')->label(__('ux.review_publish'))->icon('heroicon-o-eye')->visible(fn (Review $r) => $r->status !== 'published')->action(fn (Review $record) => $record->update(['status' => 'published'])),
            Action::make('hide')->label(__('ux.review_hide'))->icon('heroicon-o-eye-slash')->visible(fn (Review $r) => $r->status === 'published')->action(fn (Review $record) => $record->update(['status' => 'hidden'])),
        ])->defaultSort('id', 'desc');
    }

    public static function getPages(): array
    {
        return ['index' => ReviewResource\Pages\ManageReview::route('/')];
    }
}
