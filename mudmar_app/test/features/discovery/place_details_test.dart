import 'package:mudmar_app/l10n/localization.dart';
import 'package:mudmar_app/features/favorites/favorite_controller.dart';
import 'package:mudmar_app/features/memberships/checkout_screen.dart';
import 'package:mudmar_app/features/memberships/slot_checkout_screen.dart';
import '../../support/auth_fixture.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/domain/opening_hours.dart';
import 'package:mudmar_app/features/discovery/domain/place_details.dart';
import 'package:mudmar_app/features/discovery/presentation/place_screen.dart';
import 'package:mudmar_app/features/discovery/presentation/place_support_screens.dart';

const plans = [
  PlacePackage(
    id: '1',
    name: 'اشتراك شهر',
    price: 299,
    days: 30,
    description: 'أجهزة اللياقة والمقاومة · حصص جماعية · المسبح والساونا',
  ),
  PlacePackage(id: '2', name: 'اشتراك ٣ أشهر', price: 799, days: 90),
  PlacePackage(id: '3', name: 'اشتراك سنة', price: 2499, days: 365),
];
Venue venue({
  bool timed = false,
  bool mixed = false,
  List<PlacePackage> packages = plans,
}) => Venue(
  id: '1',
  name: 'وقت اللياقة — الياسمين',
  district: 'الياسمين',
  price: 299,
  rating: 4.8,
  distance: 1.2,
  image: 'assets/design/4_43_imgGymPhoto.png',
  bookingType: mixed
      ? 'both'
      : timed
      ? 'slots'
      : 'packages',
  section: 'men',
  reviewCount: 128,
  description:
      'تجهيزات حديثة، مرافق متكاملة، وفريق يساعدك تستمتع بتجربتك. اختر الحجز اللي يناسب يومك.',
  packages: packages,
  imageCount: 3,
  photos: const [
    PlacePhoto('assets/design/4_43_imgGymPhoto.png', 'صالة الأجهزة'),
    PlacePhoto('assets/design/4_43_imgGymPhoto1.png', 'المسبح'),
  ],
  amenities: const [
    'مدرب شخصي',
    'إرشاد تغذوي',
    'حصص جماعية',
    'مسبح',
    'ساونا',
    'خزائن',
    'دش',
    'مناشف',
    'تكييف',
    'واي فاي',
    'مواقف',
    'مقهى',
    'مصعد',
    'قسم رجال',
    'قسم نساء',
    'قسم عائلي',
    'وصول لذوي الإعاقة',
    'غرفة صلاة',
  ],
  openingHours: [
    for (final day in [0, 1, 2, 3, 4, 5, 6])
      OpeningPeriod(weekday: day, opensAt: 0, closesAt: 1439),
  ],
  address: 'شارع أنس بن مالك، الرياض',
  reviewPreview: 'مكان مرتب، تجهيزات متنوعة، وطاقم متعاون.',
);

class DetailsFake implements PlaceDetailsRepository {
  final packagePages = <int>[];
  int slotRequests = 0;
  List<PlaceSlot>? customSlots;
  @override
  Future<DetailPage<PlacePackage>> packages(String id, {int page = 1}) async {
    packagePages.add(page);
    return DetailPage(plans, 3, null);
  }

  @override
  Future<DetailPage<PlacePhoto>> photos(String id, {int page = 1}) async =>
      DetailPage(venue().photos, 2, null);
  @override
  Future<DetailPage<Venue>> branches(
    String id, {
    int page = 1,
    double? latitude,
    double? longitude,
  }) async => DetailPage([venue(), venue(), venue()], 3, null);
  @override
  Future<DetailPage<PlaceResource>> resources(
    String id, {
    int page = 1,
  }) async => const DetailPage(
    [
      PlaceResource('r1', 'ملعب ١', [60]),
    ],
    1,
    null,
  );
  @override
  Future<DetailPage<PlaceSlot>> slots(
    String resourceId,
    DateTime date,
    int duration, {
    int page = 1,
  }) async {
    slotRequests++;
    if (customSlots != null) {
      return DetailPage(customSlots!, customSlots!.length, null);
    }
    return DetailPage(
      [
        for (var i = 0; i < 6; i++)
          PlaceSlot(
            DateTime.utc(date.year, date.month, date.day, 15 + i),
            DateTime.utc(date.year, date.month, date.day, 16 + i),
            120 + i * 10,
            i != 1,
          ),
      ],
      6,
      null,
    );
  }
}

void main() {
  test(
    'slot periods use Riyadh time at noon, 5 PM and midnight boundaries',
    () {
      final cases = {
        '2026-12-10T08:59:00Z': PlaceSlotPeriod.morning,
        '2026-12-10T09:00:00Z': PlaceSlotPeriod.afternoon,
        '2026-12-10T13:59:00Z': PlaceSlotPeriod.afternoon,
        '2026-12-10T14:00:00Z': PlaceSlotPeriod.evening,
        '2026-12-10T20:59:00Z': PlaceSlotPeriod.evening,
        '2026-12-10T21:00:00Z': PlaceSlotPeriod.morning,
      };
      for (final entry in cases.entries) {
        final start = DateTime.parse(entry.key);
        expect(
          PlaceSlot(
            start,
            start.add(const Duration(hours: 1)),
            100,
            true,
          ).period,
          entry.value,
        );
      }
    },
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    final loader = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await loader.load();
  });
  Future<DetailsFake> launch(
    WidgetTester tester,
    String? section, {
    bool timed = false,
    bool mixed = false,
    double height = 844,
    double width = 390,
    Locale locale = const Locale('ar'),
    DetailsFake? repository,
    List<PlacePackage> packages = plans,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 20);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = repository ?? DetailsFake();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/slot-checkout',
          builder: (_, state) =>
              SlotCheckoutScreen(selection: state.extra as SlotCheckout),
        ),
        GoRoute(
          path: '/checkout',
          builder: (_, state) =>
              CheckoutScreen(selection: state.extra as MembershipCheckout),
        ),
        GoRoute(
          path: '/',
          builder: (_, _) => section == 'packages'
              ? const Scaffold()
              : PlaceScreen(
                  id: '1',
                  section: section,
                  initialPlace: venue(
                    timed: timed,
                    mixed: mixed,
                    packages: packages,
                  ),
                ),
        ),
        GoRoute(
          path: '/places/1/packages',
          pageBuilder: (_, state) => PlacePackagesPage(
            key: state.pageKey,
            id: '1',
            initialPlace: venue(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(SignedInAuthController.new),
          authClientProvider.overrideWithValue(favoriteTestClient()),
          placeDetailsRepositoryProvider.overrideWithValue(repo),
        ],
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      ),
    );
    if (section == 'packages') router.push('/places/1/packages');
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final context = tester.element(find.byType(MaterialApp));
      for (final asset in [
        '4_43_imgGymPhoto.png',
        '4_43_imgGymPhoto1.png',
        'place_imgTiltedGoogleMap.png',
      ]) {
        await precacheImage(AssetImage('assets/design/$asset'), context);
      }
    });
    await tester.pumpAndSettle();
    return repo;
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('CAPTURE_PLACE')) return;
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('/tmp/mudmar-place-preview').create(recursive: true);
      await File(
        '/tmp/mudmar-place-preview/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final section in ['packages', 'gallery', 'branches', 'facilities']) {
    testWidgets('$section renders without overflow at mobile width', (
      tester,
    ) async {
      await launch(tester, section);
      await capture(tester, section);
      expect(tester.takeException(), isNull);
    });
  }
  for (final timed in [false, true]) {
    testWidgets('${timed ? 'time' : 'package'} details render all sections', (
      tester,
    ) async {
      await launch(tester, null, timed: timed, height: timed ? 1891 : 1832);
      await capture(tester, timed ? 'time-details' : 'details');
      expect(tester.takeException(), isNull);
    });
  }
  for (final language in ['ar', 'en']) {
    for (final width in [320.0, 390.0]) {
      testWidgets(
        'place rating summary stays separated in $language at $width',
        (tester) async {
          final locale = Locale(language);
          final strings = lookupAppLocalizations(locale);
          await launch(tester, null, width: width, locale: locale);
          final count = find.text(
            strings.basedOnReviews(language == 'ar' ? '١٢٨' : '128'),
          );
          await tester.dragUntilVisible(
            count,
            find.byType(ListView).first,
            const Offset(0, -400),
          );
          await tester.pumpAndSettle();
          final rating = find.text(language == 'ar' ? '٤٫٨' : '4.8');
          final title = find.text(strings.experiencesThatMakeADifference);
          expect(
            tester.getRect(count).overlaps(tester.getRect(rating)),
            isFalse,
          );
          expect(
            tester.getRect(count).top,
            greaterThan(tester.getRect(title).bottom),
          );
          expect(tester.takeException(), isNull);
          await capture(tester, 'rating-$language-${width.toInt()}');
        },
      );
    }
  }
  testWidgets('short screens scroll packages with a fixed continue button', (
    tester,
  ) async {
    await launch(tester, 'packages', height: 420);
    final button = find.text('متابعة');
    final before = tester.getCenter(button);
    final list = find.descendant(
      of: find.byType(PlacePackagesSheet),
      matching: find.byType(ListView),
    );
    final first = tester.getTopLeft(find.text(plans.first.name));
    await tester.drag(list, const Offset(0, -70));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text(plans.first.name)).dy,
      lessThan(first.dy),
    );
    expect(tester.getCenter(button), before);
    await tester.tapAt(const Offset(10, 15));
    await tester.pumpAndSettle();
    expect(find.byType(PlacePackagesSheet), findsNothing);
  });
  for (final footer in [false, true]) {
    testWidgets(
      'single package skips picker from ${footer ? "footer" : "card"}',
      (tester) async {
        final repo = await launch(
          tester,
          null,
          height: 1832,
          packages: [plans.last],
        );
        expect(find.text('كل الباقات'), findsNothing);
        await tester.tap(
          footer ? find.text('متابعة الحجز').last : find.text(plans.last.name),
        );
        await tester.pumpAndSettle();
        expect(repo.packagePages, isEmpty);
        expect(
          find.byType(PlacePackagesSheet, skipOffstage: false),
          findsNothing,
        );
        expect(find.byType(CheckoutScreen), findsOneWidget);
        expect(find.text(plans.last.name), findsOneWidget);
      },
    );
  }
  for (final plan in plans) {
    testWidgets('tapping package ${plan.id} preselects it through checkout', (
      tester,
    ) async {
      await launch(tester, null, height: 1832);
      await tester.tap(find.text(plan.name));
      await tester.pumpAndSettle();
      final sheet = find.byType(PlacePackagesSheet);
      expect(sheet, findsOneWidget);
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('متابعة')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(CheckoutScreen),
          matching: find.text(plan.name),
        ),
        findsOneWidget,
      );
    });
  }
  testWidgets(
    'package picker shows each price once and continues with the chosen plan',
    (tester) async {
      final repo = await launch(tester, 'packages');
      expect(repo.packagePages, [1]);
      expect(tester.getTopLeft(find.byType(BottomSheet)).dy, greaterThan(100));
      expect(find.text('أجهزة اللياقة والمقاومة'), findsOneWidget);
      expect(find.text('٢٩٩ ر.س'), findsOneWidget);
      await tester.tap(find.text('اشتراك ٣ أشهر'));
      await tester.pumpAndSettle();
      expect(find.text('أجهزة اللياقة والمقاومة'), findsNothing);
      expect(find.text('٧٩٩ ر.س'), findsOneWidget);
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(find.text('تأكيد الاشتراك'), findsOneWidget);
      expect(find.text('اشتراك ٣ أشهر'), findsOneWidget);
      expect(
        find.textContaining('إرسال الطلب لا يفعّل الاشتراك'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'date changes clear selection and unavailable slots cannot be selected',
    (tester) async {
      final repo = await launch(tester, null, timed: true, height: 1891);
      expect(repo.slotRequests, 1);
      await tester.tap(find.text('محجوز'));
      await tester.pumpAndSettle();
      expect(find.text('اختر التاريخ والوقت'), findsOneWidget);
      await tester.tap(find.text('١٨:٠٠'));
      await tester.pumpAndSettle();
      expect(find.text('متابعة الحجز'), findsOneWidget);
      final dates = find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == 46,
      );
      await tester.tap(dates.at(1));
      await tester.pumpAndSettle();
      expect(repo.slotRequests, 2);
      expect(find.text('اختر التاريخ والوقت'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'mixed venue switches modes and only continues with a current slot',
    (tester) async {
      final repo = await launch(tester, null, mixed: true, width: 320);
      expect(repo.slotRequests, 0);
      expect(find.text('اختر باقة'), findsOneWidget);
      await tester.tap(find.text('احجز موعدًا'));
      await tester.pumpAndSettle();
      expect(repo.slotRequests, 1);
      expect(find.text('اشتراك شهر'), findsNothing);
      await capture(tester, 'mixed-times');
      await tester.tap(find.text('١٨:٠٠'));
      await tester.pumpAndSettle();
      expect(find.text('متابعة الحجز'), findsOneWidget);
      expect(find.text('١٨:٠٠ — ١٩:٠٠'), findsOneWidget);
      expect(find.text('١٢٠ ر.س'), findsNWidgets(2));
      await capture(tester, 'mixed-selected');
      await tester.tap(
        find.descendant(
          of: find.byType(SegmentedButton<bool>),
          matching: find.text('باقات'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('متابعة الحجز'), findsNothing);
      expect(find.text('اشتراك شهر'), findsOneWidget);
      await tester.tap(find.text('احجز موعدًا'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('اختر باقة'));
      await tester.pumpAndSettle();
      expect(find.text('اشتراك شهر'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('selected date and time opens functional slot checkout', (
    tester,
  ) async {
    await launch(tester, null, timed: true, height: 2100);
    await tester.tap(find.text('١٨:٠٠'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('متابعة الحجز').first);
    await tester.pumpAndSettle();
    expect(find.byType(SlotCheckoutScreen), findsOneWidget);
    expect(find.text('تأكيد الحجز'), findsOneWidget);
    expect(find.textContaining('إتمام الحجز سيكون متاحًا'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('detail favorite uses the shared catalog selection', (
    tester,
  ) async {
    await launch(tester, null);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PlaceScreen)),
    );
    expect(container.read(favoriteProvider('1')).value, isFalse);
    await tester.tap(find.byTooltip('إضافة للمفضلة'));
    await tester.pumpAndSettle();
    expect(container.read(favoriteProvider('1')).value, isTrue);
    expect(find.byTooltip('إزالة من المفضلة'), findsOneWidget);
  });
  test(
    'detail feed retries the same page and stops after the last page',
    () async {
      final requests = <int>[];
      var fail = true;
      final feed = DetailFeed<int>((page) async {
        requests.add(page);
        if (page == 2 && fail) {
          fail = false;
          throw Exception('offline');
        }
        return DetailPage([page], 2, page == 1 ? 2 : null);
      });
      await feed.more();
      expect(requests, [1]);
      await feed.more();
      expect(feed.items, [1]);
      expect(feed.failed, isTrue);
      await feed.more();
      await feed.more();
      expect(requests, [1, 2, 2]);
      expect(feed.items, [1, 2]);
      feed.dispose();
    },
  );
  testWidgets(
    'time picker groups loaded slots into morning, afternoon and evening',
    (tester) async {
      PlaceSlot slot(int hour, int minute, {bool available = true}) {
        final start = DateTime.utc(2026, 12, 10, hour, minute);
        return PlaceSlot(
          start,
          start.add(const Duration(hours: 1)),
          100,
          available,
        );
      }

      final repo = DetailsFake()
        ..customSlots = [
          slot(8, 30),
          slot(9, 0),
          slot(13, 30, available: false),
          slot(14, 0),
        ];
      await launch(tester, null, timed: true, height: 2600, repository: repo);
      final morning = find.byKey(const ValueKey('booking-period-morning'));
      final afternoon = find.byKey(const ValueKey('booking-period-afternoon'));
      final evening = find.byKey(const ValueKey('booking-period-evening'));
      expect(
        find.descendant(of: morning, matching: find.text('الفترة الصباحية')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: morning, matching: find.text('١١:٣٠')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: afternoon, matching: find.text('الفترة العصرية')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: afternoon, matching: find.text('١٢:٠٠')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: afternoon, matching: find.text('محجوز')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: evening, matching: find.text('الفترة المسائية')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: evening, matching: find.text('١٧:٠٠')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('١٢:٠٠'));
      await tester.tap(find.text('١٢:٠٠'));
      await tester.pumpAndSettle();
      expect(find.text('متابعة الحجز'), findsOneWidget);
      expect(repo.slotRequests, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
