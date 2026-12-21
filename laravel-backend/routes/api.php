<?php

use App\Http\Controllers\Api\AiAssistantController;
use App\Http\Controllers\Api\AppleWalletController;
use App\Http\Controllers\Api\AssistantWorkspaceController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\PlaceController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\WalletController;
use App\Http\Middleware\EnsureActiveUser;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->middleware('throttle:api')->group(function () {
    Route::post('payments/{payment:idempotency_key}/callback', [PaymentController::class, 'callback'])->whereUuid('payment')->name('payments.callback');
    Route::get('payments/{reference}/return', [PaymentController::class, 'complete'])->whereUuid('reference')->name('payments.return');
    require __DIR__.'/owner.php';
    Route::post('register', [AuthController::class, 'register'])->middleware('throttle:auth');
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:auth');
    Route::post('verify-phone', [AuthController::class, 'verify'])->middleware('throttle:auth');
    Route::post('resend-verification', [AuthController::class, 'resend'])->middleware('throttle:auth');
    Route::get('amenities', [PlaceController::class, 'amenities']);
    Route::get('categories', [PlaceController::class, 'categories']);
    Route::get('places', [PlaceController::class, 'index']);
    Route::get('places/{place}', [PlaceController::class, 'show']);
    Route::get('places/{place}/reviews', [ReviewController::class, 'index']);
    Route::get('places/{place}/{collection}', [PlaceController::class, 'collection'])->whereIn('collection', ['packages', 'images', 'resources', 'reviews', 'branches']);
    Route::post('places/{place}/visits', [PlaceController::class, 'visit']);
    Route::get('resources/{resource}/availability', [PlaceController::class, 'availability']);
    Route::middleware(['auth:sanctum', EnsureActiveUser::class])->group(function () {
        Route::post('ai/assistant', AiAssistantController::class)->middleware('throttle:ai');
        Route::post('ai/search', [PlaceController::class, 'assistant'])->middleware('throttle:30,1,assistant-search');
        Route::prefix('ai')->controller(AssistantWorkspaceController::class)->group(function () {
            Route::get('chats', 'chats');
            Route::get('chats/{thread}', 'chat')->whereUuid('thread');
            Route::put('chats/{thread}', 'save')->whereUuid('thread');
            Route::delete('chats/{thread}', 'forget')->whereUuid('thread');
            Route::get('memory', 'memory');
            Route::put('memory', 'remember');
            Route::get('alerts', 'alerts');
            Route::post('alerts', 'subscribe')->middleware('throttle:10,1,assistant-alert');
            Route::delete('alerts/{id}', 'unsubscribe')->whereNumber('id');
        });
        Route::put('me/fcm-token', [AuthController::class, 'updateFcmToken']);
        Route::post('logout', [AuthController::class, 'logout']);
        Route::get('profile', [ProfileController::class, 'show']);
        Route::patch('profile', [ProfileController::class, 'update']);
        Route::post('profile/email', [ProfileController::class, 'requestEmailChange'])->middleware('throttle:auth');
        Route::post('profile/email/verify', [ProfileController::class, 'verifyEmailChange'])->middleware('throttle:auth');
        Route::put('profile/preferences', [ProfileController::class, 'preferences']);
        Route::put('profile/password', [ProfileController::class, 'password'])->middleware('throttle:auth');
        Route::get('me', fn (Request $request) => $request->user());
        Route::get('favorites/{place}', [FavoriteController::class, 'show']);
        Route::put('favorites/{place}', [FavoriteController::class, 'store']);
        Route::delete('favorites/{place}', [FavoriteController::class, 'destroy']);
        Route::get('places/{place}/review-bookings', [ReviewController::class, 'eligible']);
        Route::post('bookings/{booking}/review', [ReviewController::class, 'store']);
        Route::post('reviews/{review}/reports', [ReviewController::class, 'report']);
        Route::get('payment-options', [PaymentController::class, 'options']);
        Route::post('bookings/{booking}/checkout', [PaymentController::class, 'start'])->middleware('throttle:10,1');
        Route::post('payments/{payment:idempotency_key}/check', [PaymentController::class, 'check'])->whereUuid('payment')->middleware('throttle:20,1');
        Route::get('bookings', [BookingController::class, 'index']);
        Route::get('bookings/{booking}/wallet', [WalletController::class, 'show']);
        Route::post('bookings/{booking}/wallet', [WalletController::class, 'store'])->middleware('throttle:10,1');
        Route::get('bookings/{booking}/access', [BookingController::class, 'access']);
        Route::get('bookings/{booking}', [BookingController::class, 'show']);
        Route::post('bookings', [BookingController::class, 'store']);
        Route::post('bookings/{booking}/confirm', [BookingController::class, 'confirm']);
        Route::post('bookings/{booking}/cancel', [BookingController::class, 'cancel']);
    });
});

Route::get('wallet/apple/download/{serial}', [WalletController::class, 'download'])
    ->whereUuid('serial')->middleware(['signed', 'throttle:30,1'])->name('wallet.apple.download');
Route::prefix('wallet/apple/v1')->middleware('throttle:120,1')->group(function () {
    $controller = AppleWalletController::class;
    Route::post('devices/{device}/registrations/{type}/{serial}', [$controller, 'register'])->where('device', '[A-Za-z0-9-]{1,128}')->whereUuid('serial');
    Route::delete('devices/{device}/registrations/{type}/{serial}', [$controller, 'unregister'])->where('device', '[A-Za-z0-9-]{1,128}')->whereUuid('serial');
    Route::get('devices/{device}/registrations/{type}', [$controller, 'updates'])->where('device', '[A-Za-z0-9-]{1,128}');
    Route::get('passes/{type}/{serial}', [$controller, 'pass'])->whereUuid('serial');
    Route::post('log', [$controller, 'log']);
});
