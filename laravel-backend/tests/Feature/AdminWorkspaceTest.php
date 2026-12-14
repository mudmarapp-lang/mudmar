<?php

namespace Tests\Feature;

use App\Filament\Resources\CategoryResource;
use App\Filament\Resources\PlaceResource;
use App\Filament\Resources\PlaceResource\Pages\CreatePlace;
use App\Filament\Resources\PlaceResource\Pages\EditPlace;
use App\Filament\Resources\PlaceResource\RelationManagers\BookingsRelationManager;
use App\Filament\Resources\PlaceResource\RelationManagers\ImagesRelationManager;
use App\Filament\Resources\PlaceResource\RelationManagers\OpeningHoursRelationManager;
use App\Filament\Resources\PlaceResource\RelationManagers\PackagesRelationManager;
use App\Filament\Resources\PlaceResource\RelationManagers\ResourcesRelationManager;
use App\Filament\Resources\PlaceResource\RelationManagers\ReviewsRelationManager;
use App\Filament\Resources\ResourcePriceRuleResource;
use App\Filament\Resources\SlotBookingResource;
use App\Filament\Widgets\OperationsStats;
use App\Filament\Widgets\RecentBookings;
use App\Models\Booking;
use App\Models\Category;
use App\Models\Organization;
use App\Models\Place;
use App\Models\User;
use Database\Seeders\FigmaDemoSeeder;
use Filament\Actions\Testing\TestAction;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class AdminWorkspaceTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(FigmaDemoSeeder::class);
        $admin = User::factory()->create();
        $admin->forceFill(['is_admin' => true])->save();
        $this->actingAs($admin);
        Filament::setCurrentPanel(Filament::getPanel('admin'));
    }

    public function test_sidebar_shows_tasks_with_icons_and_hides_internal_tables(): void
    {
        $resources = Filament::getPanel('admin')->getResources();
        $visible = array_values(array_filter($resources, fn ($r) => $r::shouldRegisterNavigation()));
        $this->assertCount(10, $visible);
        foreach ($visible as $r) {
            $this->assertStringStartsWith('heroicon-o-', $r::getNavigationIcon());
        }
        $this->assertFalse(SlotBookingResource::shouldRegisterNavigation());
        $this->assertFalse(ResourcePriceRuleResource::shouldRegisterNavigation());
        $this->assertNull(PlaceResource::getNavigationGroup());
        $this->assertSame('الإعدادات', CategoryResource::getNavigationGroup());
    }

    public function test_shared_place_page_has_contextual_tabs_and_rtl(): void
    {
        $padel = Place::where('slug', 'demo-padel-yasmin')->firstOrFail();
        $gym = Place::where('slug', 'figma-fitness-time-yasmin')->firstOrFail();
        $this->get('/admin')->assertOk()->assertSee('إضافة مكان')->assertSee('متابعة الحجوزات');
        $this->get(PlaceResource::getUrl('edit', ['record' => $padel]))->assertOk()->assertSee('dir="rtl"', false)->assertSee('تفاصيل المكان')->assertSee('المعلومات الأساسية')->assertSee('طريقة الحجز والنشر')->assertSee('الملاعب والإتاحة')->assertSee('الباقات')->assertSee('الصور')->assertSee('التقييمات');
        $this->assertTrue(PackagesRelationManager::canViewForRecord($gym, EditPlace::class));
        $this->assertFalse(ResourcesRelationManager::canViewForRecord($gym, EditPlace::class));
        $football = Place::where('slug', 'demo-football-malqa')->firstOrFail();
        $this->assertFalse(PackagesRelationManager::canViewForRecord($football, EditPlace::class));
        $this->assertTrue(ResourcesRelationManager::canViewForRecord($football, EditPlace::class));
        Livewire::test(OperationsStats::class)->assertSuccessful();
        Livewire::test(RecentBookings::class)->assertSuccessful();
    }

    public function test_place_creation_redirects_to_the_combined_workspace_and_hides_internal_fields(): void
    {
        $org = Organization::firstOrFail();
        $category = Category::where('slug', 'tennis')->firstOrFail();
        Livewire::test(CreatePlace::class)->fillForm(['name' => 'مكان جديد للاختبار', 'organization_id' => $org->id, 'category_id' => $category->id, 'city' => 'الرياض', 'address' => 'عنوان تجريبي', 'booking_type' => 'both', 'status' => 'draft', 'cancellation_notice_hours' => 12])->call('create')->assertHasNoFormErrors();
        $place = Place::where('name', 'مكان جديد للاختبار')->firstOrFail();
        $this->assertSame('Asia/Riyadh', $place->timezone);
        $this->assertNotEmpty($place->slug);
        Livewire::test(EditPlace::class, ['record' => $place->id])->fillForm(['name' => 'اسم محدث'])->call('save')->assertHasNoFormErrors();
        $this->assertSame('اسم محدث', $place->fresh()->name);
    }

    public function test_package_creation_is_scoped_to_the_current_place_and_whole_riyals(): void
    {
        $place = Place::where('slug', 'demo-padel-yasmin')->firstOrFail();
        $data = ['name' => 'باقة من صفحة المكان', 'price_riyal' => 300, 'benefit_type' => 'session_credits', 'validity_days' => 30, 'session_count' => 3, 'session_duration_minutes' => 60, 'is_active' => true];
        Livewire::test(PackagesRelationManager::class, ['ownerRecord' => $place, 'pageClass' => EditPlace::class])->callAction(TestAction::make('create')->table(), data: $data)->assertHasNoActionErrors();
        $this->assertDatabaseHas('packages', ['place_id' => $place->id, 'name' => $data['name'], 'price_riyal' => 300]);
        $data['name'] = 'باقة بسعر غير صالح';
        $data['price_riyal'] = '300.50';
        Livewire::test(PackagesRelationManager::class, ['ownerRecord' => $place, 'pageClass' => EditPlace::class])->callAction(TestAction::make('create')->table(), data: $data)->assertHasActionErrors(['price_riyal']);
        $this->assertDatabaseMissing('packages', ['name' => $data['name']]);
    }

    public function test_place_map_coordinates_are_loaded_saved_and_validated(): void
    {
        $place = Place::where('slug', 'demo-padel-yasmin')->firstOrFail();
        $place->update(['latitude' => 24.7136, 'longitude' => 46.6753]);

        Livewire::test(EditPlace::class, ['record' => $place->id])
            ->assertSee(__('place-map.hint'))
            ->assertFormSet(['latitude' => $place->fresh()->latitude, 'longitude' => $place->fresh()->longitude])
            ->fillForm(['latitude' => 21.4225, 'longitude' => 39.8262])
            ->call('save')
            ->assertHasNoFormErrors();

        $this->assertEquals(21.4225, $place->fresh()->latitude);
        $this->assertEquals(39.8262, $place->fresh()->longitude);

        Livewire::test(EditPlace::class, ['record' => $place->id])
            ->fillForm(['latitude' => 91, 'longitude' => -181])
            ->call('save')
            ->assertHasFormErrors(['latitude', 'longitude']);

        $this->assertEquals(21.4225, $place->fresh()->latitude);
        $this->assertEquals(39.8262, $place->fresh()->longitude);
    }

    public function test_weekly_schedule_is_saved_in_one_action_and_preserves_existing_bookings(): void
    {
        $place = Place::where('slug', 'demo-padel-yasmin')->firstOrFail();
        $resource = $place->resources()->where('name', 'الملعب ٢')->firstOrFail();
        $bookings = Booking::where('place_id', $place->id)->pluck('total_riyal', 'id')->all();
        $data = ['weekdays' => [0, 1, 2, 3, 4, 5, 6], 'opens_at' => '08:00', 'closes_at' => '23:00', 'durations' => [60, 90], 'evening_prices' => true, 'evening_start' => '19:00', 'price_60' => 130, 'price_90' => 195, 'evening_price_60' => 160, 'evening_price_90' => 240];
        Livewire::test(ResourcesRelationManager::class, ['ownerRecord' => $place, 'pageClass' => EditPlace::class])->callAction(TestAction::make('schedule')->table($resource), data: $data)->assertHasNoActionErrors();
        $this->assertSame(7, $resource->availabilityRules()->count());
        $this->assertSame(28, $resource->priceRules()->count());
        $this->assertSame(130, $resource->priceRules()->where('duration_minutes', 60)->orderBy('starts_at')->first()->price_riyal);
        $this->assertSame($bookings, Booking::where('place_id', $place->id)->pluck('total_riyal', 'id')->all());
        $other = Place::where('slug', 'demo-tennis-narjis')->firstOrFail()->resources()->firstOrFail();
        Livewire::test(ResourcesRelationManager::class, ['ownerRecord' => $place, 'pageClass' => EditPlace::class])->assertCanNotSeeTableRecords([$other]);
    }

    public function test_all_place_relation_tabs_load_their_data_and_block_customers(): void
    {
        $place = Place::where('slug', 'demo-padel-yasmin')->firstOrFail();
        foreach ([ImagesRelationManager::class, PackagesRelationManager::class, ResourcesRelationManager::class, OpeningHoursRelationManager::class, BookingsRelationManager::class, ReviewsRelationManager::class] as $manager) {
            Livewire::test($manager, ['ownerRecord' => $place, 'pageClass' => EditPlace::class])->assertSuccessful();
        }
        $this->actingAs(User::where('email', 'figma.customer@mudmar.test')->firstOrFail());
        $this->get(PlaceResource::getUrl('edit', ['record' => $place]))->assertForbidden();
        $this->assertFalse(PackagesRelationManager::canViewForRecord($place, EditPlace::class));
    }
}
