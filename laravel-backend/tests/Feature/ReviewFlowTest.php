<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Category;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use App\Models\Review;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class ReviewFlowTest extends TestCase
{
    use RefreshDatabase;

    private function booking(User $user, ?Place $place = null): Booking
    {
        $this->travelTo(now()->setDate(2026, 12, 8)->setTime(12, 0));
        if ($place === null) {
            $organization = Organization::create(['name' => 'Test', 'slug' => (string) Str::uuid()]);
            $category = Category::create(['name' => 'Gym', 'slug' => (string) Str::uuid()]);
            $place = Place::create(['organization_id' => $organization->id, 'category_id' => $category->id,
                'name' => 'Test gym', 'slug' => (string) Str::uuid(), 'address' => 'Test', 'status' => 'published']);
        }
        $package = Package::create(['place_id' => $place->id, 'name' => 'Test package', 'price_riyal' => 100,
            'benefit_type' => 'period_access', 'validity_days' => 30]);
        $booking = app(BookingService::class)->purchasePackage($user, $package->id, (string) Str::uuid());
        $booking->update(['status' => 'completed']);

        return $booking;
    }

    private function payload(): array
    {
        return ['ratings' => ['overall' => 4, 'staff' => 5, 'cleanliness' => 3, 'facilities' => 4, 'value' => 2],
            'title' => 'تجربة جميلة', 'comment' => 'المرافق نظيفة', 'visit_date' => '2026-12-08', 'visit_type' => 'individual'];
    }

    public function test_customer_can_review_each_booking_once_including_pending_or_hidden_reviews(): void
    {
        $customer = User::factory()->create();
        $booking = $this->booking($customer);
        $url = '/api/v1/bookings/'.$booking->id.'/review';
        $this->actingAs($customer, 'sanctum')->postJson($url, $this->payload())->assertCreated()->assertJsonPath('status', 'pending');
        $this->assertDatabaseHas('reviews', ['booking_id' => $booking->id, 'user_id' => $customer->id, 'place_id' => $booking->place_id, 'rating' => 4, 'title' => 'تجربة جميلة']);
        $dimensions = Review::first()->rating_dimensions;
        $expected = $this->payload()['ratings'];
        ksort($dimensions);
        ksort($expected);
        $this->assertSame($expected, $dimensions);
        $this->assertSame(0, $booking->place->fresh()->total_reviews);
        $this->postJson($url, $this->payload())->assertConflict()->assertJsonPath('message', 'سبق أن أضفت تقييمًا لهذا الحجز.');
        Review::first()->update(['status' => 'hidden']);
        $this->postJson($url, $this->payload())->assertConflict();
        $second = $this->booking($customer, $booking->place);
        $this->postJson('/api/v1/bookings/'.$second->id.'/review', $this->payload())->assertCreated();
        $this->assertDatabaseCount('reviews', 2);
    }

    public function test_review_requires_authentication_ownership_and_active_account(): void
    {
        $owner = User::factory()->create();
        $booking = $this->booking($owner);
        $url = '/api/v1/bookings/'.$booking->id.'/review';
        $this->postJson($url, $this->payload())->assertUnauthorized();
        $this->actingAs(User::factory()->create(), 'sanctum')->postJson($url, $this->payload())->assertForbidden();
        $owner->forceFill(['is_active' => false])->save();
        $this->actingAs($owner, 'sanctum')->postJson($url, $this->payload())->assertForbidden();
        $this->assertDatabaseCount('reviews', 0);
    }

    public static function incompleteStatuses(): array
    {
        return [['pending'], ['confirmed'], ['cancelled'], ['expired']];
    }

    #[DataProvider('incompleteStatuses')]
    public function test_returns_422_for_incomplete_bookings(string $status): void
    {
        $customer = User::factory()->create();
        $booking = $this->booking($customer);
        $booking->update(['status' => $status]);
        $this->actingAs($customer, 'sanctum')->postJson('/api/v1/bookings/'.$booking->id.'/review', $this->payload())
            ->assertUnprocessable()->assertJsonPath('message', 'يمكن تقييم الحجوزات المكتملة فقط.');
        $this->assertDatabaseCount('reviews', 0);
    }

    public function test_validates_rating_dimensions_text_dates_and_visit_type(): void
    {
        $customer = User::factory()->create();
        $booking = $this->booking($customer);
        $url = '/api/v1/bookings/'.$booking->id.'/review';
        $this->actingAs($customer, 'sanctum')->postJson($url, [])->assertUnprocessable()->assertJsonValidationErrors(['ratings', 'ratings.overall', 'ratings.staff', 'ratings.cleanliness', 'ratings.facilities', 'ratings.value', 'title', 'comment', 'visit_date', 'visit_type']);
        $payload = $this->payload();
        $payload['ratings'] = ['overall' => 0, 'staff' => 6, 'cleanliness' => 1.5, 'facilities' => 'bad', 'value' => null];
        $payload['title'] = str_repeat('x', 121);
        $payload['comment'] = str_repeat('x', 2001);
        $payload['visit_date'] = '2026-12-09';
        $payload['visit_type'] = 'unknown';
        $this->postJson($url, $payload)->assertUnprocessable()->assertJsonValidationErrors(['ratings.overall', 'ratings.staff', 'ratings.cleanliness', 'ratings.facilities', 'ratings.value', 'title', 'comment', 'visit_date', 'visit_type']);
        $payload = $this->payload();
        $payload['visit_date'] = '2026-12-07';
        $this->postJson($url, $payload)->assertUnprocessable()->assertJsonPath('message', 'تاريخ الزيارة يجب أن يكون بعد إنشاء الحجز.');
        $this->assertDatabaseCount('reviews', 0);
    }

    public function test_eligible_bookings_are_paginated_and_exclude_other_users_places_and_reviewed_bookings(): void
    {
        $customer = User::factory()->create();
        $first = $this->booking($customer);
        $second = $this->booking($customer, $first->place);
        $reviewed = $this->booking($customer, $first->place);
        Review::create(['booking_id' => $reviewed->id, 'user_id' => $customer->id, 'place_id' => $first->place_id, 'rating' => 5, 'comment' => 'Good']);
        $pending = $this->booking($customer, $first->place);
        $pending->update(['status' => 'confirmed']);
        $this->booking(User::factory()->create(), $first->place);
        $this->booking($customer);
        $url = '/api/v1/places/'.$first->place_id.'/review-bookings';
        $this->actingAs($customer, 'sanctum')->getJson($url.'?per_page=1')->assertOk()->assertJsonPath('total', 2)->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $second->id);
        $this->getJson($url.'?per_page=1&page=2')->assertOk()->assertJsonPath('data.0.id', $first->id);
        $this->getJson($url.'?per_page=51')->assertUnprocessable();
    }

    public function test_public_reviews_show_only_published_content_with_safe_author_reply_and_summary(): void
    {
        $customer = User::factory()->create();
        $booking = $this->booking($customer);
        $review = Review::create(['booking_id' => $booking->id, 'user_id' => $customer->id, 'place_id' => $booking->place_id, 'rating' => 5, 'comment' => 'Good', 'status' => 'published']);
        $review->reply()->create(['user_id' => $customer->id, 'body' => 'Thank you']);
        $second = $this->booking($customer, $booking->place);
        Review::create(['booking_id' => $second->id, 'user_id' => $customer->id, 'place_id' => $booking->place_id, 'rating' => 3, 'comment' => 'Fine', 'status' => 'published']);
        $pending = $this->booking($customer, $booking->place);
        Review::create(['booking_id' => $pending->id, 'user_id' => $customer->id, 'place_id' => $booking->place_id, 'rating' => 1, 'comment' => 'Private']);
        $url = '/api/v1/places/'.$booking->place_id.'/reviews';
        $this->getJson($url.'?per_page=1')->assertOk()->assertJsonPath('total', 2)->assertJsonPath('data.0.comment', 'Fine')->assertJsonPath('summary.count', 2)->assertJsonPath('summary.distribution.5', 1)->assertJsonMissingPath('data.0.user_id');
        $this->getJson($url.'?per_page=1&page=2')->assertOk()->assertJsonPath('data.0.reply', 'Thank you')->assertJsonPath('data.0.name', $customer->name);
        $this->getJson($url.'?per_page=0')->assertUnprocessable();
        $booking->place->update(['status' => 'draft']);
        $this->getJson($url)->assertNotFound();
    }

    public function test_reports_are_authenticated_validated_private_and_idempotent(): void
    {
        $customer = User::factory()->create();
        $booking = $this->booking($customer);
        $review = Review::create(['booking_id' => $booking->id, 'user_id' => $customer->id, 'place_id' => $booking->place_id, 'rating' => 5, 'comment' => 'Good', 'status' => 'published']);
        $url = '/api/v1/reviews/'.$review->id.'/reports';
        $this->postJson($url, ['reason' => 'spam'])->assertUnauthorized();
        $this->actingAs($customer, 'sanctum')->postJson($url, ['reason' => 'bad'])->assertUnprocessable()->assertJsonValidationErrors('reason');
        $this->postJson($url, ['reason' => 'spam', 'details' => 'Promotion'])->assertCreated();
        $this->postJson($url, ['reason' => 'spam'])->assertCreated();
        $this->assertDatabaseCount('review_reports', 1);
        $this->assertDatabaseHas('review_reports', ['review_id' => $review->id, 'user_id' => $customer->id, 'reason' => 'spam', 'details' => 'Promotion']);
        $this->getJson('/api/v1/places/'.$booking->place_id.'/reviews')->assertOk()->assertJsonMissingPath('data.0.reports');
        $review->update(['status' => 'hidden']);
        $this->postJson($url, ['reason' => 'spam'])->assertNotFound();
    }
}
