<?php

namespace App\Filament\Resources;

use App\Models\Booking;
use App\Services\BookingService;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\KeyValue;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\TimePicker;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Lang;

abstract class BaseResource extends Resource
{
    public static function definition(): array
    {
        return config('admin-resources.'.class_basename(static::getModel()), []);
    }

    public static function canViewAny(): bool
    {
        return (bool) (Auth::user()?->is_admin && Auth::user()?->is_active);
    }

    public static function canView(Model $record): bool
    {
        return static::canViewAny();
    }

    public static function canCreate(): bool
    {
        return static::canViewAny() && (static::definition()['editable'] ?? false);
    }

    public static function canEdit(Model $record): bool
    {
        return static::canCreate();
    }

    public static function canDelete(Model $record): bool
    {
        return false;
    }

    public static function canDeleteAny(): bool
    {
        return false;
    }

    public static function shouldRegisterNavigation(): bool
    {
        return array_key_exists(class_basename(static::getModel()), config('admin-navigation'));
    }

    public static function getNavigationIcon(): string
    {
        return config('admin-navigation.'.class_basename(static::getModel()).'.icon', 'heroicon-o-document-text');
    }

    public static function getNavigationSort(): ?int
    {
        return config('admin-navigation.'.class_basename(static::getModel()).'.sort');
    }

    public static function getNavigationGroup(): ?string
    {
        return config('admin-navigation.'.class_basename(static::getModel()).'.settings', false) ? __('ux.settings') : null;
    }

    public static function getModelLabel(): string
    {
        return __('admin.models.'.class_basename(static::getModel()).'.singular');
    }

    public static function getPluralModelLabel(): string
    {
        return __('admin.models.'.class_basename(static::getModel()).'.plural');
    }

    private static function translatedValue(mixed $value): string
    {
        return is_string($value) && Lang::has('admin.values.'.$value) ? __('admin.values.'.$value) : (string) $value;
    }

    public static function form(Schema $schema): Schema
    {
        $components = [];
        foreach (static::definition()['fields'] as $name => $field) {
            $type = $field['type'];
            $component = match ($type) {
                'boolean' => Toggle::make($name),
                'enum' => Select::make($name)->options(collect($field['options'])->mapWithKeys(fn ($label, $value) => [$value => static::translatedValue($value)])->all()),
                'foreignId' => isset($field['relationship']) ? Select::make($name)->relationship($field['relationship'], $field['title'])->searchable()->preload() : TextInput::make($name)->integer(),
                'text' => Textarea::make($name)->rows(3),
                'jsonb' => KeyValue::make($name),
                'date' => DatePicker::make($name),
                'time' => TimePicker::make($name)->seconds(false),
                'timestampTz' => DateTimePicker::make($name)->timezone('Asia/Riyadh')->seconds(false),
                'money' => TextInput::make($name)->integer()->minValue(0)->step(1)->suffix(__('admin.sar'))->rules(['regex:/^\d+$/D'])->helperText(__('admin.whole_riyal')),
                'integer', 'smallInteger', 'unsignedInteger', 'bigInteger' => TextInput::make($name)->integer()->minValue(0),
                'decimal' => TextInput::make($name)->numeric(),
                'password' => TextInput::make($name)->password()->minLength(12)->dehydrated(fn ($state) => filled($state))->required(fn (string $operation) => $operation === 'create'),
                'email' => TextInput::make($name)->email(),
                default => TextInput::make($name)->maxLength(255),
            };
            if ($name !== 'password') {
                $component->required($field['required'] ?? false);
            }
            if (array_key_exists('default', $field)) {
                $component->default($field['default']);
            }
            if ($field['unique'] ?? false) {
                $component->unique(ignoreRecord: true);
            }
            if ($name === 'weekday') {
                $component = Select::make($name)->options(__('admin.weekdays'))->required();
            }
            if ($name === 'amenities') {
                continue;
            }
            $components[] = $component->label(__('admin.fields.'.$name));
        }
        if (class_basename(static::getModel()) === 'Place') {
            $components[] = Select::make('amenities')->label(__('admin.fields.amenities'))->relationship('amenities', 'name')->multiple()->preload();
        }

        return $schema->components($components)->columns(2);
    }

    public static function table(Table $table): Table
    {
        $columns = [TextColumn::make('id')->label(__('admin.fields.id'))->sortable()];
        foreach (static::definition()['columns'] as $name) {
            $field = static::definition()['fields'][$name] ?? [];
            if ($name === 'path' && class_basename(static::getModel()) === 'PlaceImage') {
                $column = ImageColumn::make('path')->disk('public')->label(__('admin.fields.path'));
            } elseif (($field['type'] ?? null) === 'boolean' || in_array($name, ['is_admin', 'is_active'])) {
                $column = IconColumn::make($name)->label(__('admin.fields.'.$name))->boolean();
            } else {
                $key = isset($field['relationship']) ? $field['relationship'].'.'.$field['title'] : $name;
                $column = TextColumn::make($key)->label(__('admin.fields.'.$name))->limit(45)->sortable();
                if (in_array($field['type'] ?? '', ['string', 'email', 'enum'])) {
                    $column->searchable();
                }
                if (str_ends_with($name, '_riyal')) {
                    $column->formatStateUsing(fn ($state) => number_format((int) $state, 0).' '.__('admin.sar'));
                }
            }
            if (($field['type'] ?? '') === 'enum') {
                $column->formatStateUsing(fn ($state) => static::translatedValue($state));
            }
            if ($name === 'weekday') {
                $column->formatStateUsing(fn ($state) => __('admin.weekdays.'.$state));
            }
            $columns[] = $column;
        }
        $actions = [ViewAction::make()];
        if (static::definition()['editable']) {
            $actions[] = EditAction::make();
        }
        if (static::getModel() === Booking::class) {
            $actions[] = Action::make('confirm')->label(__('admin.actions.confirm'))->requiresConfirmation()->visible(fn (Booking $record) => $record->status === 'pending' && $record->type === 'package')->action(fn (Booking $record) => app(BookingService::class)->confirm($record, Auth::user()));
            $actions[] = Action::make('cancel')->label(__('admin.actions.cancel'))->color('danger')->requiresConfirmation()->visible(fn (Booking $record) => in_array($record->status, ['pending', 'confirmed']))->action(fn (Booking $record) => app(BookingService::class)->cancel($record, Auth::user()));
        }

        return $table->columns($columns)->recordActions($actions)->defaultSort('id', 'desc');
    }
}
