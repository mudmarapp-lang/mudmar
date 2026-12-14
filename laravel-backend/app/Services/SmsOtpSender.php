<?php

namespace App\Services;

use App\Contracts\SmsGateway;

class SmsOtpSender
{
    public function send(string $phone, string $code): void
    {
        $driver = config('sms.gateways.'.config('sms.default').'.driver');
        abort_unless(is_string($driver) && is_a($driver, SmsGateway::class, true), 503, 'خدمة الرسائل النصية غير مهيأة حاليًا.');
        app($driver)->send($phone, "رمز التحقق لحساب مضمار: {$code}\nصالح لمدة ١٠ دقائق.");
    }
}
