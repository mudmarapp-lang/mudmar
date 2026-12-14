<?php

namespace App\Services\Sms;

use App\Contracts\SmsGateway;

class LocalSmsGateway implements SmsGateway
{
    public function send(string $phone, string $message): void
    {
        abort_unless(app()->environment('local'), 503, 'Local SMS is only available in local development.');
    }
}
