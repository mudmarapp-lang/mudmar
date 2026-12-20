<?php

use App\Services\Payments\GeideaGateway;

return [
    'url' => env('PAYMENT_BASE_URL'),
    'default' => env('PAYMENT_GATEWAY'),
    'gateways' => [
        'geidea' => [
            'driver' => GeideaGateway::class,
            'mode' => env('GEIDEA_MODE', 'sandbox'),
            'sandbox' => ['key' => env('GEIDEA_SANDBOX_PUBLIC_KEY'), 'password' => env('GEIDEA_SANDBOX_API_PASSWORD')],
            'live' => ['key' => env('GEIDEA_PUBLIC_KEY'), 'password' => env('GEIDEA_API_PASSWORD')],
        ],
    ],
];
