<?php

namespace App\Filament\Resources\PaymentWebhookEventResource\Pages;

use App\Filament\Resources\PaymentWebhookEventResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePaymentWebhookEvent extends ManageRecords
{
    protected static string $resource = PaymentWebhookEventResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
