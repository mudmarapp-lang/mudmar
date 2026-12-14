<?php

namespace App\Filament\Resources;

use App\Models\Organization;
use App\Models\Place;
use Filament\Actions\Action;
use Filament\Forms\Components\Hidden;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Components\View;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

class PlaceResource extends BaseResource
{
    protected static ?string $model = Place::class;

    public static function basicFields(): array
    {
        return [
            TextInput::make('name')->label(__('admin.fields.name'))->required()->maxLength(255)->helperText(__('ux.name_hint')),
            Select::make('category_id')->label(__('admin.fields.category_id'))->relationship('category', 'name')->searchable()->preload()->required(),
            Select::make('organization_id')->label(__('admin.fields.organization_id'))->relationship('organization', 'name')->searchable()->preload()->required()
                ->default(fn () => Organization::where('is_active', true)->value('id'))
                ->createOptionForm([TextInput::make('name')->label(__('admin.fields.name'))->required()->maxLength(255)])
                ->createOptionUsing(fn (array $data) => Organization::create(['name' => $data['name'], 'slug' => 'organization-'.Str::lower(Str::random(12))])->id),
            Textarea::make('description')->label(__('admin.fields.description'))->rows(3)->columnSpanFull(),
            Toggle::make('is_recommended')->label(__('admin.fields.is_recommended'))->helperText(__('ux.recommended_hint'))->default(false),
        ];
    }

    public static function locationFields(): array
    {
        return [
            TextInput::make('city')->label(__('admin.fields.city'))->required()->default('الرياض')->maxLength(255),
            TextInput::make('district')->label(__('admin.fields.district'))->maxLength(255),
            TextInput::make('address')->label(__('admin.fields.address'))->required()->maxLength(255)->columnSpanFull(),
            Hidden::make('latitude')->nullable()->rules(['numeric', 'between:-90,90']),
            Hidden::make('longitude')->nullable()->rules(['numeric', 'between:-180,180']),
            View::make('filament.forms.place-map')->columnSpanFull(),
            TextInput::make('phone')->label(__('admin.fields.phone'))->tel()->maxLength(30),
            TextInput::make('whatsapp')->label(__('admin.fields.whatsapp'))->tel()->maxLength(30),
            Select::make('amenities')->label(__('admin.fields.amenities'))->relationship('amenities', 'name')->multiple()->searchable()->preload()->columnSpanFull(),
        ];
    }

    public static function bookingFields(): array
    {
        return [
            Select::make('section')->label(__('admin.fields.section'))->options(['men' => __('admin.values.men_only'), 'women' => __('admin.values.women_only'), 'both' => __('admin.values.both_sections')])->default('both')->required()->in(['men', 'women', 'both']),
            Select::make('booking_type')->label(__('admin.fields.booking_type'))->options(['packages' => __('admin.values.packages'), 'slots' => __('admin.values.slots'), 'both' => __('admin.values.both')])->default('packages')->required()->helperText(__('ux.booking_hint')),
            Select::make('status')->label(__('ux.visible_status'))->options(['draft' => __('ux.draft'), 'published' => __('ux.published'), 'archived' => __('ux.archived')])->default('draft')->required()->helperText(__('ux.draft_hint')),
            TextInput::make('cancellation_notice_hours')->label(__('admin.fields.cancellation_notice_hours'))->integer()->minValue(0)->default(12)->required(),
            Textarea::make('cancellation_policy')->label(__('admin.fields.cancellation_policy'))->rows(3)->columnSpanFull(),
        ];
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Section::make(__('ux.basic'))->icon('heroicon-o-map-pin')->schema(static::basicFields())->columns(2),
            Section::make(__('ux.location_contact'))->icon('heroicon-o-map')->schema(static::locationFields())->columns(2)->collapsible(),
            Section::make(__('ux.booking_setup'))->icon('heroicon-o-calendar-days')->schema(static::bookingFields())->columns(2),
        ])->columns(1);
    }

    public static function table(Table $table): Table
    {
        return $table->modifyQueryUsing(fn (Builder $query) => $query->with('images'))->columns([
            ImageColumn::make('cover')->label(__('ux.photos'))->disk('public')->getStateUsing(fn (Place $record) => ($record->images->firstWhere('is_cover', true) ?? $record->images->first())?->path),
            TextColumn::make('name')->label(__('admin.fields.name'))->searchable()->sortable()->description(fn (Place $record) => $record->district.'، '.$record->city),
            TextColumn::make('category.name')->label(__('admin.fields.category_id'))->badge(),
            IconColumn::make('is_recommended')->label(__('admin.fields.is_recommended'))->boolean(),
            TextColumn::make('visit_count')->label(__('admin.fields.visit_count'))->numeric()->sortable(),
            TextColumn::make('booking_type')->label(__('admin.fields.booking_type'))->formatStateUsing(fn ($state) => __('admin.values.'.$state))->badge(),
            TextColumn::make('status')->label(__('admin.fields.status'))->formatStateUsing(fn ($state) => __('admin.values.'.$state))->badge()->color(fn ($state) => match ($state) {
                'published' => 'success','draft' => 'warning',default => 'gray'
            }),
        ])->filters([
            SelectFilter::make('category')->label(__('admin.fields.category_id'))->relationship('category', 'name'),
            SelectFilter::make('section')->label(__('admin.fields.section'))->options(['men' => __('admin.values.men_only'), 'women' => __('admin.values.women_only'), 'both' => __('admin.values.both_sections')]),
            SelectFilter::make('booking_type')->label(__('admin.fields.booking_type'))->options(['packages' => __('admin.values.packages'), 'slots' => __('admin.values.slots'), 'both' => __('admin.values.both')]),
            SelectFilter::make('status')->label(__('admin.fields.status'))->options(['draft' => __('ux.draft'), 'published' => __('ux.published'), 'archived' => __('ux.archived')]),
        ])->recordUrl(fn (Place $record) => static::getUrl('edit', ['record' => $record]))
            ->recordActions([Action::make('manage')->label(__('ux.manage_place'))->icon('heroicon-o-pencil-square')->url(fn (Place $record) => static::getUrl('edit', ['record' => $record]))])
            ->defaultSort('id', 'desc')->emptyStateIcon('heroicon-o-map-pin');
    }

    public static function getRelations(): array
    {
        return [
            PlaceResource\RelationManagers\ImagesRelationManager::class,
            PlaceResource\RelationManagers\PackagesRelationManager::class,
            PlaceResource\RelationManagers\ResourcesRelationManager::class,
            PlaceResource\RelationManagers\OpeningHoursRelationManager::class,
            PlaceResource\RelationManagers\BookingsRelationManager::class,
            PlaceResource\RelationManagers\ReviewsRelationManager::class,
        ];
    }

    public static function getPages(): array
    {
        return ['index' => PlaceResource\Pages\ManagePlace::route('/'), 'create' => PlaceResource\Pages\CreatePlace::route('/create'), 'edit' => PlaceResource\Pages\EditPlace::route('/{record}/edit')];
    }
}
