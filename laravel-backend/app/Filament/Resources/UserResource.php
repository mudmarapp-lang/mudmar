<?php

namespace App\Filament\Resources;

use App\Models\User;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class UserResource extends BaseResource
{
    protected static ?string $model = User::class;

    public static function getNavigationLabel(): string
    {
        return __('ux.customers');
    }

    public static function table(Table $table): Table
    {
        return parent::table($table)->modifyQueryUsing(fn (Builder $query) => $query->withCount(['bookings', 'customerPackages']))->columns([
            TextColumn::make('name')->label(__('admin.fields.name'))->searchable()->description(fn (User $r) => $r->is_admin ? __('admin.fields.is_admin') : null),
            TextColumn::make('email')->label(__('admin.fields.email'))->searchable(),
            TextColumn::make('phone')->label(__('admin.fields.phone'))->placeholder('—'),
            TextColumn::make('bookings_count')->label(__('ux.bookings'))->sortable(),
            TextColumn::make('customer_packages_count')->label(__('ux.packages'))->sortable(),
            IconColumn::make('is_active')->label(__('admin.fields.is_active'))->boolean(),
        ]);
    }

    public static function getPages(): array
    {
        return ['index' => UserResource\Pages\ManageUser::route('/')];
    }
}
