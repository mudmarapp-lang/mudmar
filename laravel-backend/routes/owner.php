<?php

use App\Http\Controllers\Api\Owner\AuthController;
use App\Http\Controllers\Api\Owner\MemberController;
use App\Http\Controllers\Api\Owner\OperationsController;
use App\Http\Controllers\Api\Owner\OrganizationController;
use App\Http\Controllers\Api\Owner\PlaceContentController;
use App\Http\Controllers\Api\Owner\PlaceController;
use App\Http\Controllers\Api\Owner\RoleController;
use App\Http\Middleware\EnsureActiveUser;
use Illuminate\Support\Facades\Route;

Route::post('owner/login', [AuthController::class, 'login'])->middleware('throttle:auth');
Route::prefix('owner')->name('owner.')->middleware(['auth:sanctum', EnsureActiveUser::class])->group(function (): void {
    Route::put('me/fcm-token', [App\Http\Controllers\Api\AuthController::class, 'updateFcmToken']);
    Route::get('places', [OperationsController::class, 'places']);
    Route::get('dashboard', [OperationsController::class, 'dashboard']);
    Route::get('bookings', [OperationsController::class, 'bookings']);
    Route::get('bookings/{booking}', [OperationsController::class, 'booking'])->whereNumber('booking');
    Route::post('bookings/{booking}/confirm', [OperationsController::class, 'confirmBooking'])->whereNumber('booking');
    Route::post('bookings/{booking}/collect-payment', [OperationsController::class, 'collectPayment'])->whereNumber('booking');
    Route::post('bookings/{booking}/cancel', [OperationsController::class, 'cancelBooking'])->whereNumber('booking');
    Route::get('bookings/{booking}/{collection}', [OperationsController::class, 'history'])->whereNumber('booking')->whereIn('collection', ['payments', 'history']);
    Route::get('booking-requests', [OperationsController::class, 'requests']);
    Route::get('booking-requests/{entry}', [OperationsController::class, 'requestDetail'])->whereNumber('entry');
    Route::post('booking-requests/{entry}/accept', [OperationsController::class, 'accept'])->whereNumber('entry');
    Route::post('booking-requests/{entry}/reject', [OperationsController::class, 'reject'])->whereNumber('entry');
    Route::get('places/{place}/booking-options/{collection}', [OperationsController::class, 'options'])->whereNumber('place')->whereIn('collection', ['resources', 'packages']);
    Route::post('places/{place}/quote', [OperationsController::class, 'quote'])->whereNumber('place');
    Route::get('places/{place}/resources/{resource}/availability', [OperationsController::class, 'availability'])->whereNumber('place')->whereNumber('resource');
    Route::post('places/{place}/bookings', [OperationsController::class, 'manual'])->whereNumber('place');
    Route::post('checkins/resolve', [OperationsController::class, 'resolve'])->middleware('throttle:30,1');
    Route::post('checkins', [OperationsController::class, 'checkIn'])->middleware('throttle:30,1');
    Route::get('organizations', [OrganizationController::class, 'index']);
    Route::post('organizations', [OrganizationController::class, 'store']);
    Route::prefix('organizations/{organization}')->group(function (): void {
        Route::get('/', [OrganizationController::class, 'show']);
        Route::patch('/', [OrganizationController::class, 'update']);
        Route::get('billing', [OrganizationController::class, 'billing']);
        Route::put('billing', [OrganizationController::class, 'saveBilling']);
        Route::get('access', [OrganizationController::class, 'access']);
        Route::get('permissions', [OrganizationController::class, 'permissions']);
        Route::apiResource('roles', RoleController::class);
        Route::apiResource('users', MemberController::class)->parameters(['users' => 'member']);
        Route::get('places', [PlaceController::class, 'index']);
        Route::post('places', [PlaceController::class, 'store']);
        Route::get('places/{place}', [PlaceController::class, 'show']);
        Route::patch('places/{place}', [PlaceController::class, 'update']);
        Route::prefix('places/{place}')->group(function (): void {
            Route::get('amenity-options', [PlaceController::class, 'amenityOptions']);
            Route::post('images/{image}/move', [PlaceContentController::class, 'moveImage'])->whereNumber('image');
            Route::get('{collection}', [PlaceContentController::class, 'index'])->whereIn('collection', ['resources', 'packages', 'images', 'hours', 'amenities', 'reviews', 'bookings']);
            Route::post('resources', [PlaceContentController::class, 'saveResource']);
            Route::get('resources/{resource}', [PlaceContentController::class, 'resource']);
            Route::patch('resources/{resource}', [PlaceContentController::class, 'saveResource']);
            Route::get('resources/{resource}/schedule', [PlaceContentController::class, 'schedule']);
            Route::put('resources/{resource}/schedule', [PlaceContentController::class, 'saveSchedule']);
            Route::get('resources/{resource}/exceptions', [PlaceContentController::class, 'exceptions']);
            Route::put('resources/{resource}/exceptions', [PlaceContentController::class, 'saveException']);
            Route::delete('resources/{resource}/exceptions/{exception}', [PlaceContentController::class, 'deleteException'])->whereNumber('exception');
            Route::post('packages', [PlaceContentController::class, 'savePackage']);
            Route::get('packages/{package}', [PlaceContentController::class, 'package']);
            Route::patch('packages/{package}', [PlaceContentController::class, 'savePackage']);
            Route::get('packages/{package}/resources', [PlaceContentController::class, 'packageResources']);
            Route::post('hours', [PlaceContentController::class, 'saveHours']);
            Route::patch('hours/{hour}', [PlaceContentController::class, 'saveHours'])->whereNumber('hour');
            Route::delete('hours/{hour}', [PlaceContentController::class, 'deleteHours'])->whereNumber('hour');
            Route::post('images', [PlaceContentController::class, 'saveImage']);
            Route::patch('images/{image}', [PlaceContentController::class, 'saveImage'])->whereNumber('image');
            Route::delete('images/{image}', [PlaceContentController::class, 'deleteImage'])->whereNumber('image');
            Route::put('images/order', [PlaceContentController::class, 'reorderImages']);
            Route::patch('reviews/{review}', [PlaceContentController::class, 'moderateReview'])->whereNumber('review');
        });
    });
});

Route::post('booking-requests', [OperationsController::class, 'createRequest'])->middleware(['auth:sanctum', EnsureActiveUser::class, 'throttle:30,1']);
