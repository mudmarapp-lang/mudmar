<?php

namespace Database\Seeders;

use App\Models\Amenity;
use App\Models\Booking;
use App\Models\Category;
use App\Models\Favorite;
use App\Models\Organization;
use App\Models\Package;
use App\Models\Place;
use App\Models\Resource;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/** Figma values where available; additional categories are explicitly demo examples. */
class FigmaDemoSeeder extends Seeder
{
    // Illustrative points inside each Riyadh district, not actual business locations.
    private const COORDINATES = [
        'figma-fitness-time-yasmin' => [24.8214, 46.6292],
        'figma-arena-maathar' => [24.6682, 46.6743],
        'figma-pure-gym-narjis' => [24.8307, 46.6824],
        'figma-hala-fitness-sahafa' => [24.7932, 46.6431],
        'figma-fitness-time-malqa' => [24.8012, 46.6084],
        'figma-pure-gym-yasmin' => [24.8321, 46.6478],
        'figma-fitness-time-narjis' => [24.8436, 46.6705],
        'figma-hala-fitness-malqa' => [24.8116, 46.5963],
        'figma-arena-riyadh' => [24.6956, 46.6832],
        'figma-pure-gym-sahafa' => [24.8057, 46.6336],
        'demo-padel-yasmin' => [24.8143, 46.6572],
        'demo-football-malqa' => [24.7934, 46.5828],
        'demo-tennis-narjis' => [24.8523, 46.6609],
        'demo-pool-sahafa' => [24.8084, 46.6448],
        'demo-studio-malqa' => [24.8131, 46.6117],
    ];

    public function run(): void
    {
        if (app()->isProduction()) {
            throw new \RuntimeException('Sample data must not be seeded in production.');
        }
        DB::transaction(function () {
            $this->call(DatabaseSeeder::class);
            $org = Organization::firstOrCreate(['slug' => 'mudmar-demo'], ['name' => 'مضمار — بيانات تجريبية']);
            foreach (['pool' => 'مسبح', 'sauna' => 'ساونا', 'group-classes' => 'حصص جماعية', 'personal-trainer' => 'مدرب شخصي'] as $slug => $name) {
                Amenity::firstOrCreate(['slug' => $slug], ['name' => $name]);
            }
            $description = 'مساحتك لنشاطك المفضّل. تجهيزات حديثة، مرافق متكاملة، وفريق يساعدك تستمتع بتجربتك. اختر الحجز اللي يناسب يومك. بيانات تجريبية للاختبار.';
            $gyms = [
                ['fitness-time-yasmin', 'وقت اللياقة — الياسمين', 'الياسمين', 299],
                ['arena-maathar', 'أرينا — المعذر', 'المعذر', 349],
                ['pure-gym-narjis', 'بيور جيم — النرجس', 'النرجس', 249],
                ['hala-fitness-sahafa', 'هلا فتنس — الصحافة', 'الصحافة', 279],
                ['fitness-time-malqa', 'وقت اللياقة — الملقا', 'الملقا', 299],
                ['pure-gym-yasmin', 'بيور جيم — الياسمين', 'الياسمين', 249],
                ['fitness-time-narjis', 'وقت اللياقة — النرجس', 'النرجس', 299],
                ['hala-fitness-malqa', 'هلا فتنس — الملقا', 'الملقا', 279],
                ['arena-riyadh', 'أرينا — الرياض', 'العليا', 349],
                ['pure-gym-sahafa', 'بيور جيم — الصحافة', 'الصحافة', 249],
            ];
            foreach ($gyms as $i => [$slug,$name,$district,$price]) {
                $place = $this->place($org, 'figma-'.$slug, $name, 'gym', $district, 'packages', $description);
                $place->amenities()->syncWithoutDetaching(Amenity::whereIn('slug', ['parking', 'showers', 'pool', 'sauna', 'group-classes', 'personal-trainer'])->pluck('id')->all());
                $this->package($place, 'اشتراك شهر', $price, 'period_access', 30);
                if ($i === 0) {
                    $this->package($place, 'اشتراك ٣ أشهر', 799, 'period_access', 90);
                    $this->package($place, 'اشتراك سنة', 2499, 'period_access', 365);
                }
                $this->figmaImages($place, $i);
            }
            $padel = $this->place($org, 'demo-padel-yasmin', 'ملاعب مضمار — الياسمين', 'padel', 'الياسمين', 'both', $description);
            $four = $this->package($padel, 'باقة ٤ جلسات', 420, 'session_credits', 30, 4, 60);
            $eight = $this->package($padel, 'باقة ٨ جلسات', 780, 'session_credits', 60, 8, 60);
            $courts = [];
            foreach (['الملعب ١', 'الملعب ٢'] as $name) {
                $r = $this->resource($padel, $name, 120, 150);
                $four->resources()->syncWithoutDetaching([$r->id]);
                $eight->resources()->syncWithoutDetaching([$r->id]);
                $courts[] = $r;
            }
            $football = $this->place($org, 'demo-football-malqa', 'ملاعب مضمار لكرة القدم — الملقا', 'football', 'الملقا', 'slots', $description);
            foreach (['ملعب خماسي', 'ملعب سباعي'] as $i => $name) {
                $this->resource($football, $name, $i === 0 ? 200 : 300, $i === 0 ? 250 : 350);
            }
            $tennis = $this->place($org, 'demo-tennis-narjis', 'ملاعب مضمار للتنس — النرجس', 'tennis', 'النرجس', 'both', $description);
            $tennisPack = $this->package($tennis, 'باقة ٤ حصص تنس', 320, 'session_credits', 30, 4, 60);
            $tennisCourt = $this->resource($tennis, 'ملعب التنس ١', 90, 110);
            $tennisPack->resources()->syncWithoutDetaching([$tennisCourt->id]);
            $pool = $this->place($org, 'demo-pool-sahafa', 'مسبح مضمار — الصحافة', 'swimming', 'الصحافة', 'both', $description);
            $this->package($pool, 'باقة السباحة الشهرية', 350, 'period_access', 30);
            $this->resource($pool, 'مسار السباحة ١', 60, 80);
            $other = $this->place($org, 'demo-studio-malqa', 'استوديو مضمار للحركة — الملقا', 'other', 'الملقا', 'packages', $description);
            $this->package($other, 'باقة اللياقة والمرونة', 199, 'period_access', 30);

            $customer = User::firstOrCreate(['email' => 'figma.customer@mudmar.test'], ['name' => 'أحمد العتيبي', 'password' => Str::random(48)]);
            foreach ([$padel, $football, $tennis] as $place) {
                Favorite::firstOrCreate(['user_id' => $customer->id, 'place_id' => $place->id]);
            }
            $admin = User::firstOrCreate(['email' => 'figma-admin@example.test'], ['name' => 'مشرف البيانات التجريبية', 'password' => Str::password(32), 'is_admin' => true]);
            $service = app(BookingService::class);
            $date = now('Asia/Riyadh')->addDay()->toDateString();
            foreach ([17, 18] as $hour) {
                $key = 'figma-slot-'.$date.'-'.$hour;
                if (! Booking::where('user_id', $customer->id)->where('idempotency_key', $key)->exists()) {
                    $b = $service->reserveSlot($customer, $courts[1]->id, $date.'T'.$hour.':00:00+03:00', 60, $key, 'حجز تجريبي من مثال فيجما — الدفع عند الوصول');
                    $service->confirmForOwner($b, $admin);
                }
            }
            if (! Booking::where('user_id', $customer->id)->where('idempotency_key', 'figma-pending-package')->exists()) {
                $service->purchasePackage($customer, $eight->id, 'figma-pending-package', 'طلب باقة تجريبي بانتظار التأكيد — يمكنك تأكيده من لوحة الإدارة');
            }
            $gym = Place::where('slug', 'figma-fitness-time-yasmin')->firstOrFail();
            $monthly = $gym->packages()->where('name', 'اشتراك شهر')->firstOrFail();
            if (! Booking::where('user_id', $customer->id)->where('idempotency_key', 'figma-monthly-package')->exists()) {
                $b = $service->purchasePackage($customer, $monthly->id, 'figma-monthly-package', 'اشتراك تجريبي من فيجما');
                $service->confirm($b, $admin);
            }
        });
    }

    private function place(Organization $org, string $slug, string $name, string $category, string $district, string $booking, string $description): Place
    {
        [$latitude, $longitude] = self::COORDINATES[$slug];
        $place = Place::firstOrCreate(['slug' => $slug], ['organization_id' => $org->id, 'category_id' => Category::where('slug', $category)->firstOrFail()->id, 'name' => $name, 'description' => $description, 'address' => $district.'، الرياض', 'city' => 'الرياض', 'district' => $district, 'latitude' => $latitude, 'longitude' => $longitude, 'timezone' => 'Asia/Riyadh', 'booking_type' => $booking, 'status' => 'published', 'cancellation_notice_hours' => 12, 'cancellation_policy' => 'إلغاء مجاني حتى ١٢ ساعة قبل الموعد. بيانات تجريبية للاختبار.']);
        if ($place->latitude === '24.8195000' && $place->longitude === '46.6351000') {
            $place->update(['latitude' => $latitude, 'longitude' => $longitude]);
        }
        if (! $place->openingHours()->exists()) {
            foreach (range(0, 6) as $day) {
                $place->openingHours()->create(['weekday' => $day, 'opens_at' => '08:00:00', 'closes_at' => '23:00:00']);
            }
        }
        $place->amenities()->syncWithoutDetaching(Amenity::whereIn('slug', ['parking', 'changing-rooms', 'equipment-rental'])->pluck('id')->all());

        return $place;
    }

    protected function package(Place $place, string $name, int $price, string $benefit, int $days, ?int $sessions = null, ?int $duration = null): Package
    {
        return Package::firstOrCreate(['place_id' => $place->id, 'name' => $name], ['description' => $benefit === 'period_access' ? 'دخول للمكان خلال فترة صلاحية الباقة.' : 'جلسات لمدة ٦٠ دقيقة؛ حجز الموعد وفق الإتاحة.', 'price_riyal' => $price, 'benefit_type' => $benefit, 'validity_days' => $days, 'session_count' => $sessions, 'session_duration_minutes' => $duration, 'is_active' => true]);
    }

    protected function resource(Place $place, string $name, int $dayPrice, int $eveningPrice): Resource
    {
        $resource = Resource::firstOrCreate(['place_id' => $place->id, 'name' => $name], ['is_active' => true, 'slot_interval_minutes' => 30]);
        foreach ([60, 90] as $duration) {
            $resource->bookingOptions()->firstOrCreate(['duration_minutes' => $duration], ['is_active' => true]);
        }
        if (! $resource->availabilityRules()->exists()) {
            foreach (range(0, 6) as $day) {
                $resource->availabilityRules()->create(['weekday' => $day, 'starts_at' => '08:00:00', 'ends_at' => '23:00:00']);
            }
        }
        if (! $resource->priceRules()->exists()) {
            foreach (range(0, 6) as $day) {
                foreach ([60, 90] as $duration) {
                    $resource->priceRules()->create(['weekday' => $day, 'starts_at' => '08:00:00', 'ends_at' => '19:00:00', 'duration_minutes' => $duration, 'price_riyal' => $duration === 60 ? $dayPrice : (int) ceil($dayPrice * 1.5)]);
                    $resource->priceRules()->create(['weekday' => $day, 'starts_at' => '19:00:00', 'ends_at' => '23:00:00', 'duration_minutes' => $duration, 'price_riyal' => $duration === 60 ? $eveningPrice : (int) ceil($eveningPrice * 1.5)]);
                }
            }
        }

        return $resource;
    }

    private function figmaImages(Place $place, int $index): void
    {
        foreach ([1, 2] as $i) {
            $source = base_path('../dummy-backend/public/figma/gym-'.$i.'.png');
            if (! is_file($source)) {
                continue;
            }
            $path = 'demo/figma/gym-'.$i.'.png';
            if (! Storage::disk('public')->exists($path)) {
                Storage::disk('public')->put($path, file_get_contents($source));
            }
            if (! $place->images()->where('path', $path)->exists()) {
                $place->images()->create(['path' => $path, 'alt_text' => 'صورة النادي من تصميم فيجما', 'is_cover' => $i === ($index % 2 + 1) && ! $place->images()->where('is_cover', true)->exists(), 'sort_order' => $i]);
            }
        }
    }
}
