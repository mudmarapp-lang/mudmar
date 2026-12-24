<?php

namespace App\Providers;

use App\Jobs\SendBookingPush;
use App\Models\AccessPass;
use App\Models\Booking;
use App\Models\CheckIn;
use App\Models\CustomerPackage;
use App\Models\Organization;
use App\Models\OrganizationRole;
use App\Models\OrganizationUser;
use App\Models\Package;
use App\Models\Payment;
use App\Models\Place;
use App\Models\Refund;
use App\Models\Resource;
use App\Models\ResourceAvailabilityException;
use App\Models\ResourceAvailabilityRule;
use App\Models\ResourceBookingOption;
use App\Models\ResourcePriceRule;
use App\Models\SlotBooking;
use App\Models\User;
use App\Observers\AuditObserver;
use App\Observers\WalletObserver;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void {}

    public function boot(): void
    {
        date_default_timezone_set('Asia/Riyadh');
        foreach ([User::class, Organization::class, OrganizationUser::class, OrganizationRole::class, Place::class, Package::class, Resource::class, ResourceAvailabilityRule::class, ResourceAvailabilityException::class, ResourceBookingOption::class, ResourcePriceRule::class, Booking::class] as $model) {
            $model::observe(AuditObserver::class);
        }
        foreach ([User::class, Organization::class, Booking::class, CustomerPackage::class, SlotBooking::class, AccessPass::class, Place::class, Resource::class, Payment::class, Refund::class, CheckIn::class] as $model) {
            $model::observe(WalletObserver::class);
        }
        Refund::created(function (Refund $refund): void {
            if ($refund->status === 'succeeded') {
                SendBookingPush::schedule($refund->payment->booking, 'refund', $refund->id);
            }
        });
        Refund::updated(function (Refund $refund): void {
            if ($refund->status === 'succeeded' && $refund->wasChanged('status')) {
                SendBookingPush::schedule($refund->payment->booking, 'refund', $refund->id);
            }
        });
        RateLimiter::for('api', fn (Request $r) => Limit::perMinute(120)->by($r->user()?->id ?? $r->ip()));
        RateLimiter::for('ai', fn (Request $r) => [Limit::perMinute(10)->by('ai:'.$r->user()->id), Limit::perDay(100)->by('ai:'.$r->user()->id)]);
        RateLimiter::for('auth', fn (Request $r) => Limit::perMinute(5)->by($r->ip().'|'.strtolower((string) $r->input('email'))));
    }
}
