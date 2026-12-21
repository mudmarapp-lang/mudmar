<?php

namespace App\Filament\Support;

use App\Models\Booking;
use App\Services\BookingLifecycle;
use App\Services\BookingService;
use Filament\Actions\Action;
use Filament\Actions\ViewAction;
use Filament\Infolists\Components\TextEntry;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class BookingTable
{
    public static function configure(Table $table, bool $withinPlace = false): Table
    {
        return $table->modelLabel(__('admin.models.Booking.singular'))->pluralModelLabel(__('admin.models.Booking.plural'))->columns([
            TextColumn::make('reference')->label(__('ux.reference'))->limit(8)->copyable()->searchable(),
            TextColumn::make('user.name')->label(__('ux.customer'))->searchable(),
            TextColumn::make('place.name')->label(__('admin.fields.place_id'))->searchable()->hidden($withinPlace),
            TextColumn::make('appointment')->label(__('ux.booking_when'))->getStateUsing(fn (Booking $r) => $r->type === 'package' ? $r->packageBooking?->name_snapshot : $r->slotBooking?->starts_at->format('d/m/Y H:i'))->description(fn (Booking $r) => $r->slotBooking?->resource?->name),
            TextColumn::make('total_riyal')->label(__('admin.fields.total_riyal'))->formatStateUsing(fn ($state) => number_format((int) $state).' '.__('admin.sar')),
            TextColumn::make('status')->getStateUsing(fn (Booking $record) => app(BookingLifecycle::class)->status($record))->label(__('ux.status'))->badge()->formatStateUsing(fn ($state) => __('admin.values.'.$state))->color(fn ($state) => match ($state) {
                'confirmed','completed' => 'success','pending' => 'warning','cancelled' => 'danger',default => 'gray'
            }),
        ])->filters([
            SelectFilter::make('status')->label(__('ux.status'))->options(collect(['pending', 'confirmed', 'completed', 'cancelled', 'expired'])->mapWithKeys(fn ($v) => [$v => __('admin.values.'.$v)])->all())->query(fn (Builder $query, array $data) => filled($data['value'] ?? null) ? app(BookingLifecycle::class)->filterStatus($query, $data['value']) : $query),
            SelectFilter::make('type')->label(__('admin.fields.type'))->options(['package' => __('admin.values.package'), 'slot' => __('admin.values.slot')]),
        ])->recordActions([
            ViewAction::make()->modalHeading(__('ux.booking_summary'))->slideOver()->schema([
                TextEntry::make('reference')->label(__('ux.reference'))->copyable(), TextEntry::make('user.name')->label(__('ux.customer')), TextEntry::make('place.name')->label(__('admin.fields.place_id')),
                TextEntry::make('status')->getStateUsing(fn (Booking $record) => app(BookingLifecycle::class)->status($record))->label(__('ux.status'))->formatStateUsing(fn ($state) => __('admin.values.'.$state)),
                TextEntry::make('slotBooking.starts_at')->label(__('admin.fields.starts_at'))->visible(fn (Booking $record) => $record->type === 'slot')->dateTime('d/m/Y H:i', 'Asia/Riyadh')->placeholder('—'),
                TextEntry::make('slotBooking.ends_at')->label(__('admin.fields.ends_at'))->visible(fn (Booking $record) => $record->type === 'slot')->dateTime('d/m/Y H:i', 'Asia/Riyadh')->placeholder('—'),
                TextEntry::make('slotBooking.resource.name')->label(__('admin.fields.resource_id'))->visible(fn (Booking $record) => $record->type === 'slot')->placeholder('—'),
                TextEntry::make('packageBooking.name_snapshot')->label(__('admin.fields.package_id'))->visible(fn (Booking $record) => $record->type === 'package')->placeholder('—'),
                TextEntry::make('total_riyal')->label(__('admin.fields.total_riyal'))->formatStateUsing(fn ($state) => number_format((int) $state).' '.__('admin.sar')),
                TextEntry::make('cancellation_policy_snapshot')->label(__('admin.fields.cancellation_policy'))->placeholder('—'), TextEntry::make('notes')->label(__('admin.fields.notes'))->placeholder('—'),
            ]),
            Action::make('confirm')->label(__('admin.actions.confirm'))->icon('heroicon-o-check-circle')->color('success')->requiresConfirmation()->visible(fn (Booking $r) => app(BookingLifecycle::class)->canConfirm($r))->action(fn (Booking $record) => app(BookingService::class)->confirm($record, auth()->user())),
            Action::make('cancel')->label(__('admin.actions.cancel'))->icon('heroicon-o-x-circle')->color('danger')->requiresConfirmation()->visible(fn (Booking $r) => app(BookingLifecycle::class)->canCancel($r, true))->action(fn (Booking $record) => app(BookingService::class)->cancel($record, auth()->user())),
        ])->defaultSort('id', 'desc');
    }
}
