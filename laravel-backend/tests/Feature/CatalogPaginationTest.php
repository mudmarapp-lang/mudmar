<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class CatalogPaginationTest extends TestCase
{
    use RefreshDatabase;

    public function test_server_sorts_and_filters_before_paginating_and_preserves_parameters(): void
    {
        CarbonImmutable::setTestNow(CarbonImmutable::parse('2026-12-08 15:00:00', 'Asia/Riyadh'));
        $organization = Organization::create(['name' => 'Catalog', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Gym', 'slug' => (string) Str::uuid()]);
        $ids = [];
        foreach ([500, 400, 300, 200, 100] as $index => $price) {
            $place = Place::create(['organization_id' => $organization->id, 'category_id' => $category->id, 'name' => 'Search venue '.$index, 'slug' => (string) Str::uuid(), 'address' => 'Test', 'status' => 'published']);
            $ids[] = $place->id;
            Package::create(['place_id' => $place->id, 'name' => 'Monthly', 'price_riyal' => $price, 'benefit_type' => 'period_access', 'validity_days' => 30]);
            if ($index > 0) {
                $place->openingHours()->create(['weekday' => 2, 'opens_at' => '08:00', 'closes_at' => '23:00']);
            }
        }
        $url = '/api/v1/places?per_page=2&sort=price&open_now=1&category_id='.$category->id.'&search=Search';
        $first = $this->getJson($url)->assertOk()->assertJsonPath('total', 4)->assertJsonPath('last_page', 2);
        $this->assertSame([$ids[4], $ids[3]], array_column($first->json('data'), 'id'));
        $this->assertCount(1, $first->json('data.0.packages'));
        $next = $first->json('next_page_url');
        $this->assertStringContainsString('sort=price', $next);
        $this->assertStringContainsString('open_now=1', $next);
        $second = $this->getJson($next)->assertOk()->assertJsonPath('current_page', 2)->assertJsonPath('next_page_url', null);
        $this->assertSame([$ids[2], $ids[1]], array_column($second->json('data'), 'id'));
        CarbonImmutable::setTestNow();
    }

    public function test_category_endpoint_is_paginated_and_page_sizes_are_bounded(): void
    {
        foreach (range(1, 3) as $number) {
            Category::create(['name' => 'Category '.$number, 'slug' => (string) Str::uuid()]);
        }
        $this->getJson('/api/v1/categories?per_page=2')->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('total', 3);
        $this->getJson('/api/v1/categories?per_page=2&page=2')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('next_page_url', null);
        foreach (['/api/v1/categories?per_page=101', '/api/v1/places?per_page=51', '/api/v1/places?page=0', '/api/v1/places?sort=distance'] as $url) {
            $this->getJson($url)->assertUnprocessable();
        }
    }
}
