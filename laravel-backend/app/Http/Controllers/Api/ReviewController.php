<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Place;
use App\Models\Review;
use App\Services\BookingLifecycle;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class ReviewController extends Controller
{
    public function index(Request $request, Place $place): array
    {
        $this->visible($place);
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:50']);
        $reviews = $place->reviews()->where('status', 'published');
        $distribution = (clone $reviews)->selectRaw('rating, count(*) as total')->groupBy('rating')->pluck('total', 'rating');
        $page = $reviews->with(['user:id,name', 'reply:id,review_id,body'])->orderByDesc('created_at')->orderByDesc('id')->paginate($data['per_page'] ?? 10)->withQueryString();
        $page->through(fn (Review $review): array => $this->present($review));

        return array_merge($page->toArray(), ['summary' => ['name' => $place->name, 'rating' => $place->aggregate_rating, 'count' => $place->review_count, 'distribution' => (object) $distribution->all()]]);
    }

    public function eligible(Request $request, Place $place): LengthAwarePaginator
    {
        $this->visible($place);
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|min:1|max:50']);

        $query = $request->user()->bookings()->getQuery()->where('place_id', $place->id);
        app(BookingLifecycle::class)->filterStatus($query, 'completed');

        return $query->whereDoesntHave('review')
            ->with(['slotBooking', 'packageBooking.customerPackage'])->orderByDesc('created_at')->orderByDesc('id')
            ->paginate($data['per_page'] ?? 10)->withQueryString()->through(fn ($booking) => (new BookingResource($booking))->resolve($request));
    }

    public function store(Request $request, Booking $booking): JsonResponse
    {
        abort_unless($booking->user_id === $request->user()->id, 403);
        $data = $request->validate([
            'ratings' => 'required|array:overall,staff,cleanliness,facilities,value',
            'ratings.overall' => 'required|integer|between:1,5',
            'ratings.staff' => 'required|integer|between:1,5',
            'ratings.cleanliness' => 'required|integer|between:1,5',
            'ratings.facilities' => 'required|integer|between:1,5',
            'ratings.value' => 'required|integer|between:1,5',
            'title' => 'required|string|max:120', 'comment' => 'required|string|max:2000',
            'visit_date' => 'required|date_format:Y-m-d|before_or_equal:today',
            'visit_type' => 'required|in:individual,group,family',
        ]);
        $review = DB::transaction(function () use ($booking, $data): Review {
            $locked = Booking::whereKey($booking->id)->lockForUpdate()->firstOrFail();
            abort_if($locked->review()->exists(), 409, 'سبق أن أضفت تقييمًا لهذا الحجز.');
            abort_unless(app(BookingLifecycle::class)->status($locked) === 'completed', 422, 'يمكن تقييم الحجوزات المكتملة فقط.');
            abort_if($data['visit_date'] < $locked->created_at->toDateString(), 422, 'تاريخ الزيارة يجب أن يكون بعد إنشاء الحجز.');
            $this->visible($locked->place);
            app(BookingService::class)->finishIfDue($locked);

            return Review::create([
                'booking_id' => $locked->id, 'user_id' => $locked->user_id, 'place_id' => $locked->place_id,
                'rating' => $data['ratings']['overall'], 'rating_dimensions' => $data['ratings'],
                'title' => trim($data['title']), 'comment' => trim($data['comment']),
                'visit_date' => $data['visit_date'], 'visit_type' => $data['visit_type'], 'status' => 'pending',
            ]);
        });

        return response()->json(['id' => $review->id, 'status' => $review->status], 201);
    }

    public function report(Request $request, Review $review): JsonResponse
    {
        $this->visible($review->place);
        abort_unless($review->status === 'published', 404);
        $data = $request->validate(['reason' => 'required|in:inappropriate,misleading,spam', 'details' => 'nullable|string|max:2000']);
        DB::table('review_reports')->insertOrIgnore([
            'review_id' => $review->id, 'user_id' => $request->user()->id,
            'reason' => $data['reason'], 'details' => $data['details'] ?? null,
            'created_at' => now(), 'updated_at' => now(),
        ]);

        return response()->json(['message' => 'تم إرسال البلاغ. شكرًا لك.'], 201);
    }

    private function visible(?Place $place): void
    {
        abort_unless($place?->status === 'published' && $place->organization?->is_active, 404);
    }

    private function present(Review $review): array
    {
        return ['id' => $review->id, 'name' => $review->user->name, 'rating' => $review->rating,
            'title' => $review->title, 'comment' => $review->comment,
            'visit_date' => $review->visit_date?->format('Y-m-d'), 'visit_type' => $review->visit_type,
            'created_at' => $review->created_at->toIso8601String(), 'reply' => $review->reply?->body];
    }
}
