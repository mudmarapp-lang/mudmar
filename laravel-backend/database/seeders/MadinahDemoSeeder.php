<?php

namespace Database\Seeders;

use App\Models\Amenity;
use App\Models\Booking;
use App\Models\Category;
use App\Models\Favorite;
use App\Models\Organization;
use App\Models\OrganizationUser;
use App\Models\Place;
use App\Models\Review;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/** Fictional Medina venues with illustrative stock photography and locations. */
class MadinahDemoSeeder extends FigmaDemoSeeder
{
    public function run(): void
    {
        if (app()->isProduction()) {
            throw new \RuntimeException('Sample data must not be seeded in production.');
        }

        $photos = $this->photos();
        DB::transaction(function () use ($photos) {
            $this->call(DatabaseSeeder::class);
            $org = Organization::firstOrCreate(['slug' => 'mudmar-madinah-demo'], ['name' => 'مضمار المدينة — بيانات تجريبية']);
            $owner = User::firstOrCreate(['email' => 'madinah.owner@mudmar.test'], ['name' => 'مشرف المكان التجريبي', 'password' => Str::random(48)]);
            OrganizationUser::firstOrCreate(['organization_id' => $org->id, 'user_id' => $owner->id], ['role' => 'owner', 'access_scope' => 'all']);
            $customer = User::firstOrCreate(['email' => 'madinah.customer@mudmar.test'], ['name' => 'سارة المدني', 'password' => Str::random(48)]);
            $venues = [
                ['quba-fitness', 'نادي قباء للياقة', 'gym', 'قباء', 'packages', 299, 24.439271, 39.615753],
                ['aziziyah-fitness', 'نادي العزيزية الرياضي', 'gym', 'العزيزية', 'packages', 249, 24.434006, 39.524953],
                ['aqiq-women', 'استوديو العقيق للسيدات', 'gym', 'العقيق', 'packages', 349, 24.465285, 39.576252],
                ['uhud-fitness', 'نادي أحد للقوة', 'gym', 'أحد', 'packages', 279, 24.506728, 39.611918],
                ['quba-padel', 'بادل قباء', 'padel', 'قباء', 'both', 120, 24.448472, 39.620754],
                ['aqiq-padel', 'بادل العقيق', 'padel', 'العقيق', 'both', 100, 24.470669, 39.571055],
                ['aziziyah-football', 'ملاعب العزيزية لكرة القدم', 'football', 'العزيزية', 'slots', 200, 24.442499, 39.538226],
                ['uhud-tennis', 'ملاعب أحد للتنس', 'tennis', 'أحد', 'both', 90, 24.511622, 39.616716],
                ['qurban-pool', 'مسبح قربان', 'swimming', 'قربان', 'both', 60, 24.452531, 39.612334],
                ['sultanah-studio', 'استوديو سلطانة للحركة', 'other', 'سلطانة', 'packages', 199, 24.489694, 39.582291],
            ];
            $service = app(BookingService::class);
            foreach ($venues as $index => [$slug, $name, $category, $district, $type, $price, $lat, $lng]) {
                $place = Place::firstOrCreate(['slug' => 'demo-madinah-'.$slug], [
                    'organization_id' => $org->id, 'category_id' => Category::where('slug', $category)->firstOrFail()->id,
                    'name' => $name.' — تجريبي', 'description' => 'مكان رياضي تجريبي في المدينة المنورة، بتجهيزات حديثة وغرف تبديل ومواقف. الصور توضيحية والموقع تقريبي؛ ليس إعلاناً عن منشأة حقيقية.',
                    'address' => 'حي '.$district.'، المدينة المنورة', 'city' => 'المدينة المنورة', 'district' => $district,
                    'latitude' => $lat, 'longitude' => $lng, 'timezone' => 'Asia/Riyadh', 'booking_type' => $type,
                    'status' => 'published', 'cancellation_notice_hours' => 12,
                    'cancellation_policy' => 'إلغاء مجاني حتى ١٢ ساعة قبل الموعد. بيانات تجريبية.',
                ]);
                $place->amenities()->syncWithoutDetaching(Amenity::whereIn('slug', ['parking', 'showers', 'changing-rooms', 'equipment-rental'])->pluck('id')->all());
                foreach (range(0, 6) as $day) {
                    $place->openingHours()->firstOrCreate(['weekday' => $day], ['opens_at' => '08:00:00', 'closes_at' => '23:00:00']);
                }
                foreach ($photos[$category] as $i => $path) {
                    $place->images()->firstOrCreate(['path' => $path], ['alt_text' => $name.' — صورة توضيحية', 'is_cover' => $i === 0 && ! $place->images()->where('is_cover', true)->exists(), 'sort_order' => $i]);
                }
                $package = null;
                if ($type !== 'slots') {
                    $sessions = in_array($category, ['padel', 'tennis'], true);
                    $package = $this->package($place, $sessions ? 'باقة ٤ جلسات' : 'اشتراك شهر', $sessions ? $price * 4 - 60 : ($category === 'swimming' ? 350 : $price), $sessions ? 'session_credits' : 'period_access', 30, $sessions ? 4 : null, $sessions ? 60 : null);
                    if ($category === 'gym') {
                        $this->package($place, 'اشتراك ٣ أشهر', $price * 3 - 100, 'period_access', 90);
                        $this->package($place, 'اشتراك سنة', $price * 9, 'period_access', 365);
                    }
                }
                $resource = null;
                if ($type !== 'packages') {
                    foreach (range(1, $category === 'swimming' ? 1 : 2) as $number) {
                        $resource = $this->resource($place, ($category === 'swimming' ? 'مسار السباحة ' : 'الملعب ').$number, $price, $price + 30);
                        if ($package && $package->benefit_type === 'session_credits') {
                            $package->resources()->syncWithoutDetaching([$resource->id]);
                        }
                    }
                }
                Favorite::firstOrCreate(['user_id' => $customer->id, 'place_id' => $place->id]);
                $key = 'madinah-demo-'.$slug;
                $booking = Booking::where('user_id', $customer->id)->where('idempotency_key', $key)->first();
                if (! $booking) {
                    $booking = $package
                        ? $service->purchasePackage($customer, $package->id, $key, 'طلب تجريبي — الدفع عند الوصول')
                        : $service->reserveSlot($customer, $resource->id, now('Asia/Riyadh')->addDay()->toDateString().'T17:00:00+03:00', 60, $key, 'حجز تجريبي — الدفع عند الوصول');
                    $booking = $service->confirmForOwner($booking, $owner);
                }
                Review::firstOrCreate(['booking_id' => $booking->id], ['user_id' => $customer->id, 'place_id' => $place->id, 'rating' => $index % 3 === 0 ? 4 : 5, 'comment' => 'تقييم تجريبي: المكان مرتب والمرافق مريحة وتجربة الحجز سهلة.', 'status' => 'published']);
            }
        });
    }

    /** @return array<string, list<string>> */
    private function photos(): array
    {
        $ids = [
            'gym' => ['1593079831268-3381b0db4a77', '1623874514711-0f321325f318'],
            'padel' => ['1622279457486-62dcc4a431d6', '1554068865-24cecd4e34b8'],
            'football' => ['1459865264687-595d652de67e', '1526232761682-d26e03ac148e'],
            'tennis' => ['1554068865-24cecd4e34b8', '1622279457486-62dcc4a431d6'],
            'swimming' => ['1530549387789-4c1017266635', '1576013551627-0cc20b96c2a7'],
            'other' => ['1518611012118-696072aa579a', '1571019614242-c5c5dee9f50b'],
        ];
        $photos = [];
        foreach ($ids as $category => $images) {
            foreach ($images as $id) {
                $path = 'demo/madinah/'.$id.'.jpg';
                if (! Storage::disk('public')->exists($path)) {
                    $response = Http::timeout(30)->retry(2, 300)->get('https://images.unsplash.com/photo-'.$id, ['w' => 1200, 'q' => 85, 'fm' => 'jpg']);
                    $response->throw();
                    if (! str_starts_with($response->header('Content-Type') ?? '', 'image/') || @getimagesizefromstring($response->body()) === false) {
                        throw new \RuntimeException('Invalid demo photograph: '.$id);
                    }
                    if (! Storage::disk('public')->put($path, $response->body())) {
                        throw new \RuntimeException('Unable to store demo photograph: '.$path);
                    }
                }
                $photos[$category][] = $path;
            }
        }

        return $photos;
    }
}
