<?php

use App\Http\Controllers\Api\AiAssistantController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\PlaceController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Middleware\EnsureActiveUser;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->middleware('throttle:api')->group(function () {
    Route::post('register', [AuthController::class, 'register'])->middleware('throttle:auth');
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:auth');
    Route::post('verify-email', [AuthController::class, 'verify'])->middleware('throttle:auth');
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
        Route::post('logout', [AuthController::class, 'logout']);
        Route::get('profile', [ProfileController::class, 'show']);
        Route::patch('profile', [ProfileController::class, 'update']);
        Route::put('profile/preferences', [ProfileController::class, 'preferences']);
        Route::put('profile/password', [ProfileController::class, 'password'])->middleware('throttle:auth');
        Route::get('me', fn (Request $request) => $request->user());
        Route::get('favorites/{place}', [FavoriteController::class, 'show']);
        Route::put('favorites/{place}', [FavoriteController::class, 'store']);
        Route::delete('favorites/{place}', [FavoriteController::class, 'destroy']);
        Route::get('places/{place}/review-bookings', [ReviewController::class, 'eligible']);
        Route::post('bookings/{booking}/review', [ReviewController::class, 'store']);
        Route::post('reviews/{review}/reports', [ReviewController::class, 'report']);
        Route::get('bookings', [BookingController::class, 'index']);
        Route::get('bookings/{booking}/access', [BookingController::class, 'access']);
        Route::get('bookings/{booking}', [BookingController::class, 'show']);
        Route::post('bookings', [BookingController::class, 'store']);
        Route::post('bookings/{booking}/confirm', [BookingController::class, 'confirm']);
        Route::post('bookings/{booking}/cancel', [BookingController::class, 'cancel']);
    });
});
