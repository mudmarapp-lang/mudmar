<?php

return [
    'apple' => [
        'enabled' => env('APPLE_WALLET_ENABLED', false),
        'pass_type_id' => env('APPLE_WALLET_PASS_TYPE_ID'),
        'team_id' => env('APPLE_WALLET_TEAM_ID'),
        'certificate' => env('APPLE_WALLET_CERTIFICATE'),
        'private_key' => env('APPLE_WALLET_PRIVATE_KEY'),
        'key_password' => env('APPLE_WALLET_KEY_PASSWORD', ''),
        'wwdr_certificate' => env('APPLE_WALLET_WWDR_CERTIFICATE'),
    ],
    'google' => [
        'enabled' => env('GOOGLE_WALLET_ENABLED', false),
        'test_user_id' => env('GOOGLE_WALLET_TEST_USER_ID'),
        'issuer_id' => env('GOOGLE_WALLET_ISSUER_ID'),
        'service_account' => env('GOOGLE_WALLET_SERVICE_ACCOUNT'),
        'logo_url' => env('GOOGLE_WALLET_LOGO_URL'),
    ],
];
