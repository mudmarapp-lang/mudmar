<?php

namespace App\Filament\Resources;

use App\Models\PaymentWebhookEvent;

class PaymentWebhookEventResource extends BaseResource
{
    protected static ?string $model = PaymentWebhookEvent::class;

    public static function getPages(): array
    {
        return ['index' => PaymentWebhookEventResource\Pages\ManagePaymentWebhookEvent::route('/')];
    }
}
