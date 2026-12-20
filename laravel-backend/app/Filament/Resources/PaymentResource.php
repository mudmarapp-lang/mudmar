<?php

namespace App\Filament\Resources;

use App\Models\Payment;
use Filament\Actions\ViewAction;
use Filament\Infolists\Components\TextEntry;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\Lang;

class PaymentResource extends BaseResource
{
    protected static ?string $model = Payment::class;

    public static function table(Table $table): Table
    {
        return $table->modifyQueryUsing(fn (Builder $query) => $query->with('booking.user', 'booking.place'))->columns([
            TextColumn::make('booking.user.name')->label(__('ux.customer'))->searchable(),
            TextColumn::make('booking.place.name')->label(__('admin.fields.place_id'))->searchable(),
            TextColumn::make('amount_riyal')->label(__('admin.fields.amount_riyal'))->formatStateUsing(fn ($state) => number_format((int) $state).' '.__('admin.sar'))->sortable(),
            TextColumn::make('provider')->label(__('admin.fields.provider'))->formatStateUsing(fn ($state) => Lang::has('admin.values.'.$state) ? __('admin.values.'.$state) : $state),
            TextColumn::make('needs_review')->label(__('Refund review'))->formatStateUsing(fn ($state) => $state ? __('Review required') : '—'),
            TextColumn::make('status')->label(__('ux.status'))->badge()->formatStateUsing(fn ($state) => __('admin.values.'.$state)),
            TextColumn::make('created_at')->label(__('admin.fields.created_at'))->dateTime('d/m/Y H:i', 'Asia/Riyadh')->sortable(),
        ])->filters([SelectFilter::make('status')->label(__('ux.status'))->options(collect(['pending', 'paid', 'failed', 'partially_refunded', 'refunded'])->mapWithKeys(fn ($v) => [$v => __('admin.values.'.$v)])->all())])
            ->recordActions([ViewAction::make()->slideOver()->schema([
                TextEntry::make('booking.reference')->label(__('ux.reference')), TextEntry::make('booking.user.name')->label(__('ux.customer')), TextEntry::make('booking.place.name')->label(__('admin.fields.place_id')), TextEntry::make('amount_riyal')->label(__('admin.fields.amount_riyal'))->formatStateUsing(fn ($state) => number_format((int) $state).' '.__('admin.sar')), TextEntry::make('status')->label(__('ux.status'))->formatStateUsing(fn ($state) => __('admin.values.'.$state)), TextEntry::make('provider')->label(__('admin.fields.provider'))->formatStateUsing(fn ($state) => $state === 'pay_on_arrival' ? __('admin.values.pay_on_arrival') : $state), TextEntry::make('paid_at')->label(__('admin.fields.paid_at'))->dateTime('d/m/Y H:i', 'Asia/Riyadh')->placeholder('—'),
            ])])->defaultSort('id', 'desc');
    }

    public static function getPages(): array
    {
        return ['index' => PaymentResource\Pages\ManagePayment::route('/')];
    }
}
