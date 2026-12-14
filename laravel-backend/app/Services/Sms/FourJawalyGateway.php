<?php

namespace App\Services\Sms;

use App\Contracts\SmsGateway;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;

class FourJawalyGateway implements SmsGateway
{
    public function send(string $phone, string $message): void
    {
        $settings = config('sms.gateways.4jawaly');
        abort_unless(! empty($settings['username']) && ! empty($settings['password']) && ! empty($settings['sender']), 503, 'خدمة الرسائل النصية غير مهيأة حاليًا.');
        try {
            $response = Http::withBasicAuth($settings['username'], $settings['password'])
                ->acceptJson()->asJson()->connectTimeout(5)->timeout(15)
                ->post('https://api-sms.4jawaly.com/api/v1/account/area/sms/send', [
                    'messages' => [[
                        'text' => $message,
                        'numbers' => ['966'.substr($phone, 1)],
                        'sender' => $settings['sender'],
                    ]],
                ]);
        } catch (ConnectionException) {
            abort(503, 'تعذّر إرسال رمز التحقق. حاول لاحقًا.');
        }
        abort_unless($response->successful() && (int) $response->json('code') === 200, 503, 'تعذّر إرسال رمز التحقق. حاول لاحقًا.');
    }
}
