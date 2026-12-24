<?php

namespace App\Jobs;

use App\Models\PaymentWebhookEvent;
use App\Services\PaymentService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class VerifyPaymentCallback implements ShouldQueue
{
    use Queueable;

    public int $tries = 4;

    public array $backoff = [5, 20, 60];

    public function __construct(public int $eventId) {}

    public function handle(PaymentService $service): void
    {
        $event = PaymentWebhookEvent::with('payment')->find($this->eventId);
        if (! $event?->payment || $event->processed_at) {
            return;
        }

        $service->check($event->payment, recheck: true);
    }
}
