<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use App\Models\Review;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\TestCase;

class PlaceReviewStatsTest extends TestCase
{
    use RefreshDatabase;

    private function place(): Place
    {
        $organization = Organization::create(['name' => 'Ratings test', 'slug' => (string) Str::uuid()]);
        $category = Category::create(['name' => 'Gym', 'slug' => (string) Str::uuid()]);

        return Place::create(['organization_id' => $organization->id, 'category_id' => $category->id,
            'name' => 'Ratings venue', 'slug' => (string) Str::uuid(), 'address' => 'Test',
            'latitude' => 24.8, 'longitude' => 46.6, 'status' => 'published']);
    }

    private function review(Place $place, int $rating, string $status): Review
    {
        $user = User::factory()->create();
        $package = Package::create(['place_id' => $place->id, 'name' => 'Test package', 'price_riyal' => 299,
            'benefit_type' => 'period_access', 'validity_days' => 30]);
        $booking = app(BookingService::class)->purchasePackage($user, $package->id, (string) Str::uuid());

        return Review::create(['user_id' => $user->id, 'place_id' => $place->id, 'booking_id' => $booking->id,
            'rating' => $rating, 'comment' => 'Test review', 'status' => $status]);
    }

    public function test_stats_include_all_published_reviews_and_match_list_detail_and_nearby(): void
    {
        $place = $this->place();
        foreach (range(1, 11) as $number) {
            $this->review($place, 5, 'published');
        }
        $this->review($place, 1, 'published');
        $this->review($place, 1, 'pending');
        $this->review($place, 1, 'hidden');
        $other = $this->place();
        $this->review($other, 2, 'published');
        foreach (['/api/v1/places', '/api/v1/places?latitude=24.8&longitude=46.6&radius_km=5'] as $url) {
            $rows = $this->getJson($url)->assertOk()->json('data');
            $row = collect($rows)->firstWhere('id', $place->id);
            $this->assertSame(12, $row['review_count']);
            $this->assertEqualsWithDelta(56 / 12, $row['aggregate_rating'], 0.000001);
        }
        $detail = $this->getJson('/api/v1/places/'.$place->id)->assertOk()->assertJsonCount(10, 'reviews');
        $this->assertSame(12, $detail->json('review_count'));
        $this->assertEqualsWithDelta(56 / 12, $detail->json('aggregate_rating'), 0.000001);
    }

    public function test_unrated_places_and_moderation_changes_are_reflected_without_fake_zero_ratings(): void
    {
        $place = $this->place();
        $review = $this->review($place, 4, 'pending');
        $this->getJson('/api/v1/places/'.$place->id)->assertOk()->assertJsonPath('aggregate_rating', null)->assertJsonPath('review_count', 0);
        $review->update(['status' => 'published']);
        $response = $this->getJson('/api/v1/places/'.$place->id)->assertOk()->assertJsonPath('review_count', 1);
        $this->assertEquals(4, $response->json('aggregate_rating'));
        $review->update(['status' => 'hidden']);
        $this->getJson('/api/v1/places')->assertOk()->assertJsonPath('data.0.aggregate_rating', null)->assertJsonPath('data.0.review_count', 0);
    }

    public function test_stored_totals_follow_bulk_updates_deletions_and_transaction_rollbacks(): void
    {
        $place = $this->place();
        $first = $this->review($place, 4, 'published');
        $second = $this->review($place, 2, 'pending');
        DB::table('reviews')->where('id', $second->id)->update(['status' => 'published']);
        $this->assertSame(2, $place->fresh()->total_reviews);
        $this->assertSame(6, $place->fresh()->rating_sum);
        $this->assertEquals(3, $place->fresh()->avg_rating);
        DB::table('reviews')->where('id', $first->id)->update(['rating' => 5]);
        $this->assertSame(7, $place->fresh()->rating_sum);
        $this->assertEquals(3.5, $place->fresh()->avg_rating);
        DB::beginTransaction();
        DB::table('reviews')->where('place_id', $place->id)->update(['status' => 'hidden']);
        $this->assertSame(0, $place->fresh()->total_reviews);
        $this->assertNull($place->fresh()->avg_rating);
        DB::rollBack();
        $this->assertSame(2, $place->fresh()->total_reviews);
        $this->assertEquals(3.5, $place->fresh()->avg_rating);
        DB::table('reviews')->where('place_id', $place->id)->delete();
        $this->assertSame(0, $place->fresh()->total_reviews);
        $this->assertSame(0, $place->fresh()->rating_sum);
        $this->assertNull($place->fresh()->avg_rating);
    }

    public function test_catalog_reads_stored_values_without_aggregating_reviews(): void
    {
        $place = $this->place();
        $this->review($place, 5, 'published');
        DB::enableQueryLog();
        DB::flushQueryLog();
        $this->getJson('/api/v1/places')->assertOk()->assertJsonPath('data.0.total_reviews', 1);
        $this->getJson('/api/v1/places/'.$place->id)->assertOk()->assertJsonPath('total_reviews', 1);
        $queries = DB::getQueryLog();
        DB::disableQueryLog();
        foreach ($queries as $query) {
            if (str_contains(strtolower($query['query']), 'reviews')) {
                $this->assertDoesNotMatchRegularExpression('/\b(avg|sum|count)\s*\(/i', $query['query']);
            }
        }
    }
}
