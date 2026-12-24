<?php

namespace App\Http\Middleware;

use App\Models\Package;
use App\Models\Resource;
use App\Services\StoreReviewer;
use Closure;
use Illuminate\Http\Request;

class EnsureActiveUser
{
    public function handle(Request $request, Closure $next)
    {
        abort_unless($request->user()?->is_active, 403, __('Account is inactive.'));

        $user = $request->user();
        if (($user->currentAccessToken()->name ?? null) === StoreReviewer::TOKEN) {
            abort_unless(StoreReviewer::credential($user, (string) $user->phone), 403);
            $route = $request->route()->uri();
            abort_if(in_array($route, [
                'api/v1/profile/email', 'api/v1/profile/email/verify', 'api/v1/profile/password',
                'api/v1/bookings/{booking}/checkout', 'api/v1/reviews/{review}/reports',
            ], true), 403);

            if ($route === 'api/v1/payment-options') {
                return response()->json(['online' => false]);
            }
            if ($request->isMethod('post') && $route === 'api/v1/bookings') {
                $slot = $request->input('type') === 'slot';
                $item = $slot ? Resource::query() : Package::query();
                $id = $request->integer($slot ? 'resource_id' : 'package_id');
                abort_unless($item->whereKey($id)->whereHas('place.organization',
                    fn ($query) => $query->where('slug', StoreReviewer::ORGANIZATION))->exists(),
                    403, 'Select a demo venue from your favorites.');
                abort_if($request->input('payment_method') === 'online'
                    || $request->input('confirmation_method') === 'online', 403);
            }
        }

        $user = $request->user();
        if (in_array($request->header('Accept-Language'), ['ar', 'en'], true)) {
            $field = ($user->currentAccessToken()->name ?? null) === 'owner-app' ? 'owner_notification_locale' : 'notification_locale';
            if ($user->{$field} !== app()->getLocale()) {
                $user->forceFill([$field => app()->getLocale()])->saveQuietly();
            }
        }

        return $next($request);
    }
}
