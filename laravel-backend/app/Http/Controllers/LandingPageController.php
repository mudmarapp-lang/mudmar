<?php

namespace App\Http\Controllers;

use Illuminate\Contracts\View\View;
use Illuminate\Support\Uri;

class LandingPageController extends Controller
{
    public function __invoke(): View
    {
        $applicationUrl = Uri::of(config('app.url'));

        $webAppUrl = Uri::of($applicationUrl->scheme().'://app.'.$applicationUrl->host())
            ->withPort($applicationUrl->port())
            ->withPath('/');

        return view('welcome', [
            'webAppUrl' => (string) $webAppUrl,
            'appStoreUrl' => config('services.mobile_app.app_store_url'),
            'googlePlayUrl' => config('services.mobile_app.google_play_url'),
            'footerLinks' => array_filter([
                'الخصوصية' => config('services.mobile_app.privacy_url'),
                'الشروط والأحكام' => config('services.mobile_app.terms_url'),
                'تواصل معنا' => config('services.mobile_app.contact_url'),
            ]),
        ]);
    }
}
