<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

class SetLocale
{
    public function handle(Request $request, Closure $next)
    {
        $locale = config('app.locale', 'ar');
        if ($request->is('api/*')) {
            $locale = $request->getPreferredLanguage(['ar', 'en']) ?? $locale;
        } else {
            $requested = $request->query('lang');
            if (in_array($requested, ['ar', 'en'], true)) {
                $locale = $requested;
                if ($request->hasSession()) {
                    $request->session()->put('locale', $requested);
                }
            } elseif ($request->hasSession()) {
                $locale = $request->session()->get('locale', $locale);
            }
        }
        app()->setLocale(in_array($locale, ['ar', 'en'], true) ? $locale : 'ar');

        return $next($request);
    }
}
