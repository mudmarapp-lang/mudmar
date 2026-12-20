<?php

use App\Services\Sms\FourJawalyGateway;
use App\Services\Sms\LocalSmsGateway;
use App\Services\Sms\LogSmsGateway;

return [
    'default' => env('SMS_GATEWAY', '4jawaly'),
    'gateways' => [
        '4jawaly' => [
            'driver' => FourJawalyGateway::class,
            'username' => env('4JAWALY_USERNAME'),
            'password' => env('4JAWALY_PASSWORD'),
            'sender' => env('4JAWALY_SENDER_NAME'),
        ],
        'local' => ['driver' => LocalSmsGateway::class],
        'log' => ['driver' => LogSmsGateway::class],
    ],
];
