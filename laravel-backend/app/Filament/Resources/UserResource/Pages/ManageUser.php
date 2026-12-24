<?php

namespace App\Filament\Resources\UserResource\Pages;

use App\Filament\Resources\UserResource;
use App\Jobs\SendCampaign;
use App\Models\Place;
use Filament\Actions\Action;
use Filament\Actions\CreateAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Pages\ManageRecords;
use Illuminate\Support\Arr;

class ManageUser extends ManageRecords
{
    protected static string $resource = UserResource::class;

    protected function getHeaderActions(): array
    {
        $actions = static::getResource()::canCreate() ? [CreateAction::make()] : [];
        $en = app()->isLocale('en');
        $actions[] = Action::make('broadcast')
            ->visible(fn () => auth()->user()?->is_admin && auth()->user()->is_active)
            ->label($en ? 'Send offer or discount' : 'إرسال عرض أو خصم')
            ->modalDescription($en ? 'Each customer can receive one promotion every 24 hours. Identical offers are skipped. Push and email follow their settings.' : 'يصل لكل عميل عرض واحد كل ٢٤ ساعة حسب تفضيلات الإشعارات والبريد، ولا يُعاد إرسال العرض نفسه.')
            ->schema([
                Select::make('audience')->label($en ? 'Audience' : 'المستلمون')->required()->live()
                    ->options(['all' => $en ? 'All active customers' : 'جميع العملاء النشطين', 'favorites' => $en ? 'Customers who favorited a venue' : 'من أضافوا المكان إلى المفضلة']),
                Select::make('place_id')->label($en ? 'Venue' : 'المكان')->searchable()->required()
                    ->visible(fn ($get) => $get('audience') === 'favorites')
                    ->getSearchResultsUsing(fn (string $search) => Place::where('status', 'published')->whereLike('name', "%$search%")->orderBy('name')->orderBy('id')->limit(30)->pluck('name', 'id')->all())
                    ->getOptionLabelUsing(fn ($value) => Place::find($value)?->name),
                TextInput::make('title_ar')->label('العنوان بالعربية')->required()->maxLength(120)->regex('/^[^\r\n]+$/D'),
                Textarea::make('body_ar')->label('النص بالعربية')->required()->maxLength(500),
                TextInput::make('title_en')->label('English title')->required()->maxLength(120)->regex('/^[^\r\n]+$/D'),
                Textarea::make('body_en')->label('English message')->required()->maxLength(500),
            ])->modalSubmitActionLabel($en ? 'Queue offer' : 'جدولة العرض')
            ->action(function (array $data): void {
                abort_unless(auth()->user()?->is_admin && auth()->user()->is_active, 403);
                $place = $data['audience'] === 'all' ? null : Place::where('status', 'published')->findOrFail($data['place_id']);
                SendCampaign::dispatch($place?->id, Arr::only($data, ['title_ar', 'body_ar', 'title_en', 'body_en']));
            })->successNotificationTitle($en ? 'Offer queued' : 'تمت جدولة الإرسال');

        return $actions;
    }
}
