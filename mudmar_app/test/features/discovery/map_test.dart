import 'dart:io';
import 'package:mudmar_app/l10n/localization.dart';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/map_screen.dart';
import 'package:mudmar_app/features/discovery/presentation/map_filters.dart';
import 'package:mudmar_app/core/network/maps_config.dart';
import '../../support/demo_venue_repository.dart';
import 'package:mudmar_app/core/location/place_search_service.dart';
import 'package:mudmar_app/features/discovery/presentation/map_controller.dart';

class MapRepository extends DemoVenueRepository {
  final requests = <(VenueQuery, int)>[];
  bool failMore = false;
  bool failFirst = false;
  bool empty = false;
  Completer<List<VenueAmenity>>? amenityRequest;
  @override
  Future<List<VenueAmenity>> amenities() =>
      amenityRequest?.future ?? super.amenities();
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) async {
    requests.add((query, page));
    if (empty) return const VenuePage(items: [], total: 0);
    if (page == 1 && failFirst) throw Exception('offline');
    if (page == 2 && failMore) throw Exception('offline');
    return VenuePage(
      items: DemoVenueRepository.venues.skip((page - 1) * 4).take(4).toList(),
      total: 10,
      nextPage: page < 3 ? page + 1 : null,
    );
  }
}

class MapGps implements LocationService {
  int calls = 0;
  bool fail = false;
  @override
  Future<GeoPoint> current() async {
    calls++;
    if (fail) throw const LocationFailure(LocationProblem.denied);
    return const GeoPoint(24.9, 46.7);
  }

  @override
  Future<bool> openSettings({required bool app}) async => true;
}

class MapPlaces implements PlaceSearchService {
  final searches = <String>[];
  bool fail = false;
  @override
  Future<List<PlaceSuggestion>> search(String query) async {
    searches.add(query);
    if (fail) throw Exception('offline');
    return query == 'غير موجود'
        ? []
        : [
            PlaceSuggestion(
              id: query,
              title: query,
              subtitle: 'الرياض، السعودية',
            ),
          ];
  }

  @override
  Future<ResolvedLocation> resolve(PlaceSuggestion suggestion) async =>
      const ResolvedLocation(GeoPoint(26.4, 50.1), AreaAddress(city: 'الدمام'));
  @override
  Future<void> endSession() async {}
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await loader.load();
  });
  Future<ProviderContainer> launch(
    WidgetTester tester,
    String route,
    MapRepository repository, {
    MapGps? gps,
    MapPlaces? places,
    String locale = 'ar',
  }) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cache = LocationCache();
    await cache.save(
      const ResolvedLocation(
        GeoPoint(24.8, 46.6),
        AreaAddress(city: 'الرياض', neighborhood: 'الياسمين'),
      ),
      selected: true,
    );
    final container = ProviderContainer(
      overrides: [
        initialLocaleProvider.overrideWithValue(Locale(locale)),
        locationServiceProvider.overrideWithValue(gps ?? MapGps()),
        placeSearchServiceProvider.overrideWithValue(places ?? MapPlaces()),
        mapsConfiguredProvider.overrideWith((ref) async => false),
        venueRepositoryProvider.overrideWithValue(repository),
        locationCacheProvider.overrideWithValue(cache),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RepaintBoundary(
          key: ValueKey('map-capture'),
          child: MudmarApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Only count requests made by the destination, excluding the home feed.
    repository.requests.clear();
    container.read(routerProvider).go(route);
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'map opens at GPS, loads every 5 km page and shows cards only on selection',
    (tester) async {
      final repository = MapRepository();
      final container = await launch(tester, '/map', repository);
      expect(container.read(mapCenterProvider)!.latitude, 24.9);
      expect(container.read(mapFeedProvider).requireValue.items, hasLength(10));
      final requests = repository.requests
          .where((r) => r.$1.radius == 5)
          .toList();
      expect(requests.map((r) => r.$2), [1, 2, 3]);
      expect(find.byType(MapVenuePreview), findsNothing);
      container.read(mapSelectionProvider.notifier).select('venue-2');
      await tester.pumpAndSettle();
      expect(find.byType(MapVenuePreview), findsOneWidget);
      container.read(mapCenterProvider.notifier).move(const GeoPoint(25, 47));
      await tester.pumpAndSettle();
      expect(find.byType(MapVenuePreview), findsNothing);
      expect(repository.requests.last.$1.radius, 5);
      expect(repository.requests.last.$1.origin!.latitude, 25);
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.value, 5);
      expect(slider.max, 10);
      slider.onChanged!(10);
      slider.onChangeEnd!(10);
      await tester.pumpAndSettle();
      expect(container.read(mapRadiusProvider), 10);
      expect(repository.requests.last.$1.radius, 10);
      expect(repository.requests.last.$2, 3);

      expect(tester.takeException(), isNull);
    },
  );
  for (final locale in ['ar', 'en']) {
    testWidgets('empty map message follows selected radius in $locale', (
      tester,
    ) async {
      final repository = MapRepository()..empty = true;
      await launch(tester, '/map', repository, locale: locale);
      for (final radius in [5.0, 8.0, 10.0]) {
        if (radius != 5) {
          final slider = tester.widget<Slider>(find.byType(Slider));
          slider.onChanged!(radius);
          await tester.pump();
          expect(
            find.textContaining(
              locale == 'ar' ? 'لا توجد أماكن تطابق' : 'No places match',
            ),
            findsNothing,
          );
          slider.onChangeEnd!(radius);
          await tester.pumpAndSettle();
        }
        final number = formatNumber(radius, locale);
        expect(
          find.text(
            locale == 'ar'
                ? 'لا توجد أماكن تطابق بحثك ضمن $number كم'
                : 'No places match your search within $number km',
          ),
          findsOneWidget,
        );
        expect(repository.requests.last.$1.radius, radius);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('map retains partial results and retries remaining pages', (
    tester,
  ) async {
    final repository = MapRepository()..failMore = true;
    final container = await launch(tester, '/map', repository);
    expect(container.read(mapFeedProvider).requireValue.items, hasLength(4));
    repository.failMore = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(container.read(mapFeedProvider).requireValue.items, hasLength(10));
    expect(container.read(mapFeedProvider).requireValue.loadMoreError, isNull);
  });
  testWidgets(
    'Google search selects a Saudi destination without changing catalog search text',
    (tester) async {
      final places = MapPlaces();
      final repository = MapRepository();
      final container = await launch(
        tester,
        '/map',
        repository,
        places: places,
      );
      await tester.enterText(find.byType(TextField), 'برج المملكة');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(places.searches, ['برج المملكة']);
      await tester.tap(find.text('برج المملكة').last);
      await tester.pumpAndSettle();
      expect(container.read(mapCenterProvider)!.latitude, 26.4);
      expect(repository.requests.last.$1.radius, 5);
      expect(repository.requests.last.$1.text, '');
      expect(find.byType(MapVenuePreview), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('GPS denial leaves Google search usable', (tester) async {
    final gps = MapGps()..fail = true;
    final container = await launch(tester, '/map', MapRepository(), gps: gps);
    expect(container.read(mapCenterProvider), isNull);
    expect(find.text('إعادة تحديد موقعي'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'الدمام');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الدمام').last);
    await tester.pumpAndSettle();
    expect(container.read(mapCenterProvider)!.latitude, 26.4);
  });
  testWidgets('API failure exposes retry without an overlapping empty state', (
    tester,
  ) async {
    final repository = MapRepository();
    final container = await launch(tester, '/map', repository);
    repository.failFirst = true;
    container.invalidate(mapFeedProvider);
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تحميل الأماكن'), findsOneWidget);
    expect(find.text('لا توجد أماكن تطابق بحثك ضمن ٥ كم'), findsNothing);
    expect(find.text('تعديل التصفية'), findsNothing);
    repository.failFirst = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(container.read(mapFeedProvider).requireValue.items, hasLength(10));
    expect(find.byType(MapFiltersEditor), findsNothing);
  });
  testWidgets(
    'GPS recenter failure remains visible when the map already has a center',
    (tester) async {
      final gps = MapGps();
      final container = await launch(tester, '/map', MapRepository(), gps: gps);
      final center = container.read(mapCenterProvider);
      gps.fail = true;
      await tester.tap(find.byTooltip('موقعي الحالي'));
      await tester.pumpAndSettle();
      expect(
        find.text('اسمح بالوصول إلى الموقع لعرض الأماكن القريبة'),
        findsOneWidget,
      );
      expect(find.text('إعادة تحديد موقعي'), findsOneWidget);
      expect(container.read(mapCenterProvider), same(center));
      gps.fail = false;
      await tester.tap(find.text('إعادة تحديد موقعي'));
      await tester.pumpAndSettle();
      expect(find.text('إعادة تحديد موقعي'), findsNothing);
    },
  );
  testWidgets('filter drafts apply, dismiss and clear independently', (
    tester,
  ) async {
    final container = await launch(tester, '/map', MapRepository());
    await tester.tap(find.byTooltip('تصفية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسبح'));
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).filters.amenities, isEmpty);
    await tester.tap(find.byTooltip('إغلاق التصفية'));
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).filters.amenities, isEmpty);
    await tester.tap(find.byTooltip('تصفية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسبح'));
    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).filters.amenities, {'pool'});
    await tester.tap(find.byTooltip('تصفية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح الكل'));
    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).filters.amenities, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'search amenities show shimmer, retry failures and select backend values',
    (tester) async {
      final repository = MapRepository()
        ..amenityRequest = Completer<List<VenueAmenity>>();
      final container = await launch(tester, '/search', repository);
      await tester.tap(find.byTooltip('تصفية البحث'));
      await tester.pumpAndSettle();
      expect(find.byType(AmenityShimmer), findsOneWidget);
      expect(find.text('مسبح'), findsNothing);
      repository.amenityRequest!.completeError(Exception('offline'));
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تحميل الميزات والخدمات'), findsOneWidget);
      repository.amenityRequest = Completer<List<VenueAmenity>>();
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byType(AmenityShimmer), findsOneWidget);
      repository.amenityRequest!.complete(const [
        VenueAmenity(id: '99', name: 'ميزة من الخادم', slug: 'remote-feature'),
      ]);
      await tester.pumpAndSettle();
      expect(find.byType(AmenityShimmer), findsNothing);
      await tester.tap(find.text('ميزة من الخادم'));
      await tester.tap(find.text('للرجال والنساء'));
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();
      expect(container.read(queryProvider).filters.amenities, {
        'remote-feature',
      });
      expect(container.read(queryProvider).filters.section, 'both');
      expect(tester.takeException(), isNull);
    },
  );
  for (final route in ['/map', '/filters', '/location-permission']) {
    testWidgets('$route renders at phone size', (tester) async {
      await launch(tester, route, MapRepository());
      expect(tester.takeException(), isNull);
      if (const bool.fromEnvironment('CAPTURE_SCREENS')) {
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('map-capture')),
          );
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('artifacts/screenshots/${route.substring(1)}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
}
