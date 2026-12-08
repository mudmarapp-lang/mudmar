<?php

return [
    'default' => 'openrouter',
    'assistant_model' => env('OPENROUTER_MODEL'),
    'providers' => [
        'openrouter' => [
            'driver' => 'openrouter',
            'key' => env('OPENROUTER_API_KEY'),
            'url' => 'https://openrouter.ai/api/v1',
        ],
    ],
];
