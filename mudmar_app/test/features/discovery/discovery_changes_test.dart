import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/search_field.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/venue_card.dart';
import '../../support/demo_venue_repository.dart';

class ChangesRepository extends DemoVenueRepository {
  bool fail = false;
  bool emptyArea = false;
  final queries = <VenueQuery>[];
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) {
    queries.add(query);
    if (emptyArea) {
      return Future.value(const VenuePage(items: [], total: 0));
    }
    if (fail) return Future.error(Exception('offline'));
    return super.searchPage(query, page: page, perPage: perPage);
  }
}

void main() {
  setUpAll(() async {
    final font = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await font.load();
  });

  Future<ProviderContainer> launch(
    WidgetTester tester,
    ChangesRepository repo, {
    String path = '/search',
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    final cache = LocationCache();
    await cache.save(
      const ResolvedLocation(
        GeoPoint(26.4, 50.1),
        AreaAddress(city: 'الدمام', neighborhood: 'الشاطئ'),
      ),
      selected: true,
    );
    final container = ProviderContainer(
      overrides: [
        venueRepositoryProvider.overrideWithValue(repo),
        locationCacheProvider.overrideWithValue(cache),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MudmarApp()),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go(path);
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'empty home banner expands nearby search around the selected point',
    (tester) async {
      final repo = ChangesRepository()..emptyArea = true;
      final container = await launch(tester, repo, path: '/');
      tester.view.physicalSize = const Size(320, 844);
      await tester.pumpAndSettle();
      final expand = find.text('توسيع البحث إلى ١٥ كم');
      await tester.ensureVisible(expand);
      await tester.pumpAndSettle();
      expect(find.textContaining('٥ كم من موقعك'), findsOneWidget);
      expect(find.text('تغيير الموقع'), findsOneWidget);
      expect(find.text('افتح الخريطة'), findsNothing);
      await tester.tap(expand);
      await tester.pumpAndSettle();
      expect(container.read(nearbyQueryProvider).radius, 15);
      final search = repo.queries.lastWhere((query) => query.nearby);
      expect(search.radius, 15);
      expect(find.textContaining('ضمن ١٥ كم'), findsOneWidget);
      expect(find.text('نجرّب موقعًا آخر؟'), findsOneWidget);
      expect(find.text('العودة للاكتشاف'), findsOneWidget);
      expect(find.text('تغيير الموقع'), findsOneWidget);
      expect(find.text('نوسّع الدائرة؟'), findsNothing);
      expect(search.origin, container.read(locationPointProvider));
    },
  );

  testWidgets(
    'nearby caps stale radii and clearing open now keeps the radius',
    (tester) async {
      final repo = ChangesRepository()..emptyArea = true;
      final container = await launch(tester, repo, path: '/nearby');
      await tester.tap(find.text('توسيع البحث إلى ١٥ كم'));
      await tester.pumpAndSettle();
      expect(repo.queries.last.radius, 15);
      container
          .read(nearbyQueryProvider.notifier)
          .update(const VenueQuery(radius: 30, openNow: true));
      await tester.pumpAndSettle();
      expect(repo.queries.last.radius, 15);
      expect(repo.queries.last.openNow, isTrue);
      await tester.tap(find.text('عرض كل الأماكن'));
      await tester.pumpAndSettle();
      expect(repo.queries.last.openNow, isFalse);
      expect(repo.queries.last.radius, 15);
      expect(find.text('نجرّب موقعًا آخر؟'), findsOneWidget);
    },
  );

  testWidgets('search uses the home-selected center and five km by default', (
    tester,
  ) async {
    final repo = ChangesRepository();
    await launch(tester, repo);
    expect(repo.queries.last.origin!.latitude, 26.4);
    expect(repo.queries.last.origin!.longitude, 50.1);
    expect(repo.queries.last.radius, 5);
    expect(repo.queries.last.nearby, isTrue);
    expect(find.text('الدمام · الشاطئ · ضمن ٥ كم'), findsOneWidget);
  });

  testWidgets('filter radius is applied while retaining the selected center', (
    tester,
  ) async {
    final repo = ChangesRepository();
    final container = await launch(tester, repo);
    container.read(queryProvider.notifier).update(const VenueQuery(radius: 15));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('تصفية البحث'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('١٥ كم'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('١٥ كم'), findsOneWidget);
    tester.widget<Slider>(find.byType(Slider)).onChanged!(25);
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).radius, 15);
    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).radius, 25);
    expect(repo.queries.last.radius, 25);
    expect(repo.queries.last.origin!.latitude, 26.4);
  });

  testWidgets(
    'nearby radius slider reaches 1 and 15 km and applies only on confirmation',
    (tester) async {
      final repo = ChangesRepository();
      final container = await launch(tester, repo, path: '/nearby');
      await tester.tap(find.text('٥ كم'));
      await tester.pumpAndSettle();
      final slider = find.byType(Slider);
      final bounds = tester.getRect(slider);
      // The maximum is on the left in Arabic layouts.
      await tester.tapAt(Offset(bounds.left + 1, bounds.center.dy));
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(slider).value, 15);
      expect(container.read(nearbyQueryProvider).radius, 5);
      await tester.tapAt(Offset(bounds.right - 1, bounds.center.dy));
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(slider).value, 1);
      await tester.tap(find.text('تطبيق النطاق'));
      await tester.pumpAndSettle();
      expect(container.read(nearbyQueryProvider).radius, 1);
      expect(repo.queries.last.radius, 1);
    },
  );

  testWidgets(
    'empty results keep the query editable and clear restores results',
    (tester) async {
      final container = await launch(tester, ChangesRepository());
      container
          .read(queryProvider.notifier)
          .update(const VenueQuery(text: 'غير موجود'));
      await tester.pumpAndSettle();
      expect(find.text('نوسّع الدائرة؟'), findsOneWidget);
      expect(find.text('تغيير الموقع'), findsOneWidget);
      expect(find.byType(VenueSearchField), findsOneWidget);
      expect(find.text('غير موجود'), findsOneWidget);
      expect(find.text('ترتيب حسب'), findsNothing);
      await tester.tap(find.byTooltip('مسح البحث'));
      await tester.pumpAndSettle();
      expect(container.read(queryProvider).text, isEmpty);
      expect(find.text('نوسّع الدائرة؟'), findsNothing);
      expect(find.byType(VenueCard), findsWidgets);
    },
  );

  testWidgets(
    'real errors switch fully to Figma layout and retry restores results',
    (tester) async {
      final repo = ChangesRepository()..fail = true;
      await launch(tester, repo);
      expect(find.text('تعذّر تحميل الأماكن'), findsOneWidget);
      expect(find.text('العودة للاكتشاف'), findsOneWidget);
      expect(find.byType(VenueSearchField), findsNothing);
      expect(find.text('ترتيب حسب'), findsNothing);
      repo.fail = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byType(VenueSearchField), findsOneWidget);
      expect(find.text('تعذّر تحميل الأماكن'), findsNothing);
    },
  );

  testWidgets(
    'opening a place records one visit per opening rather than per rebuild',
    (tester) async {
      final repo = ChangesRepository();
      final container = await launch(tester, repo);
      await tester.tap(find.byType(VenueCard).first);
      await tester.pumpAndSettle();
      expect(find.text('تفاصيل المكان'), findsOneWidget);
      expect(repo.openedPlaces, ['venue-0']);
      await tester.pump();
      expect(repo.openedPlaces, hasLength(1));
      container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(VenueCard).first);
      await tester.pumpAndSettle();
      expect(repo.openedPlaces, ['venue-0', 'venue-0']);

      // Dispose the test-owned container before Flutter checks for pending
      // timers, so the real opening-hours clock runs its cleanup in time.
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  testWidgets(
    'sort options omit Most relevant and categories use descriptions',
    (tester) async {
      final container = await launch(
        tester,
        ChangesRepository(),
        path: '/sort',
      );
      expect(find.text('الأكثر صلة'), findsNothing);
      expect(find.text('الأقرب إليك'), findsOneWidget);
      container.read(routerProvider).go('/categories');
      await tester.pumpAndSettle();
      expect(find.text('لياقة، أجهزة وحصص جماعية'), findsOneWidget);
      expect(find.text('باقات أو حجز بالتاريخ والوقت'), findsOneWidget);
    },
  );
}
