<?php

namespace Tests\Feature;

use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class LandingPageTest extends TestCase
{
    #[DataProvider('applicationUrls')]
    public function test_public_landing_page_links_to_the_configured_web_app_host(string $applicationUrl, string $expectedUrl): void
    {
        config(['app.url' => $applicationUrl]);

        $response = $this->get('/');

        $response->assertOk()
            ->assertViewIs('welcome')
            ->assertViewHas('webAppUrl', $expectedUrl)
            ->assertSee('href="'.$expectedUrl.'"', escape: false)
            ->assertSee('lang="ar" dir="rtl"', escape: false)
            ->assertSee('افتح تطبيق الويب')
            ->assertSee('images/app-home.png');
    }

    public static function applicationUrls(): array
    {
        return [
            'production' => ['https://mudmar.sa', 'https://app.mudmar.sa/'],
            'trailing slash' => ['https://mudmar.sa/', 'https://app.mudmar.sa/'],
            'local port' => ['http://localhost:8000', 'http://app.localhost:8000/'],
            'origin only' => ['https://staging.mudmar.sa:8443/landing?campaign=one#about', 'https://app.staging.mudmar.sa:8443/'],
        ];
    }

    public function test_download_badges_link_to_configured_store_listings(): void
    {
        config([
            'services.mobile_app.app_store_url' => 'https://apps.apple.com/sa/app/mudmar/id123456789',
            'services.mobile_app.google_play_url' => 'https://play.google.com/store/apps/details?id=sa.mudmar.app',
        ]);

        $response = $this->get('/');

        $response->assertOk()
            ->assertSee('href="https://apps.apple.com/sa/app/mudmar/id123456789"', escape: false)
            ->assertSee('href="https://play.google.com/store/apps/details?id=sa.mudmar.app"', escape: false)
            ->assertDontSee('aria-disabled="true"', escape: false);
    }

    public function test_unconfigured_store_listings_show_coming_soon_without_placeholder_links(): void
    {
        config([
            'services.mobile_app.app_store_url' => null,
            'services.mobile_app.google_play_url' => null,
        ]);

        $response = $this->get('/');

        $response->assertOk()
            ->assertSee('قريبًا على')
            ->assertSee('aria-disabled="true"', escape: false)
            ->assertDontSee('href="#"', escape: false);
    }
}
