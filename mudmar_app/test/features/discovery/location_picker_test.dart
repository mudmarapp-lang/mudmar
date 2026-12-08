import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/core/location/place_search_service.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/location_picker_screen.dart';
import '../../support/demo_venue_repository.dart';

class PickerGps implements LocationService {
  @override
  Future<GeoPoint> current() async => const GeoPoint(24.8, 46.6);
  @override
  Future<bool> openSettings({required bool app}) async => true;
}

class PickerAddress implements AddressService {
  bool fail = false;
  @override
  Future<AreaAddress> reverse(GeoPoint point) async {
    if (fail) throw Exception('geocoder offline');
    return const AreaAddress(city: 'الرياض', neighborhood: 'الياسمين');
  }

  @override
  Future<List<ResolvedLocation>> search(String text) async =>
      text == 'غير موجود'
      ? []
      : const [
          ResolvedLocation(
            GeoPoint(26.4, 50.1),
            AreaAddress(city: 'الدمام', neighborhood: 'الشاطئ'),
          ),
        ];
}

class PickerPlaces implements PlaceSearchService {
  final queries = <String>[];
  final pending = <String, Completer<List<PlaceSuggestion>>>{};
  bool fail = false;
  @override
  Future<List<PlaceSuggestion>> search(String query) async {
    queries.add(query);
    if (fail) throw Exception('offline');
    if (pending.containsKey(query)) return pending[query]!.future;
    if (query == 'غير موجود') return [];
    return [PlaceSuggestion(id: query, title: query, subtitle: 'السعودية')];
  }

  @override
  Future<ResolvedLocation> resolve(PlaceSuggestion suggestion) async =>
      const ResolvedLocation(
        GeoPoint(26.4, 50.1),
        AreaAddress(city: 'الدمام', neighborhood: 'الشاطئ'),
      );

  @override
  Future<void> endSession() async {}
}

void main() {
  test(
    'city and neighborhood labels use geocoded areas without street or duplicates',
    () {
      expect(
        AreaAddress.fromPlacemark(
          const geo.Placemark(
            locality: 'الرياض',
            subLocality: 'الياسمين',
            street: 'شارع خاص',
          ),
        ).label,
        'الرياض، الياسمين',
      );
      expect(
        const AreaAddress(city: 'الرياض', neighborhood: 'الرياض').label,
        'الرياض',
      );
      expect(const AreaAddress(city: 'الرياض').label, 'الرياض');
    },
  );
  Future<ProviderContainer> launch(
    WidgetTester tester, {
    PickerPlaces? places,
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
    final container = ProviderContainer(
      overrides: [
        startupLocationProvider.overrideWith((ref) async {}),
        locationServiceProvider.overrideWithValue(PickerGps()),
        addressServiceProvider.overrideWithValue(PickerAddress()),
        placeSearchServiceProvider.overrideWithValue(places ?? PickerPlaces()),
        venueRepositoryProvider.overrideWithValue(DemoVenueRepository()),
        mapsConfiguredProvider.overrideWith((ref) async => false),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MudmarApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('حدد موقعك الحالي'));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('picker resolves GPS names but commits only after confirmation', (
    tester,
  ) async {
    final container = await launch(tester);
    expect(find.text('الرياض، الياسمين'), findsOneWidget);
    expect(container.read(locationPointProvider), isNull);
    await tester.tap(find.text('تأكيد الموقع'));
    await tester.pumpAndSettle();
    expect(container.read(locationProvider).label, 'الرياض، الياسمين');
    expect(container.read(locationPointProvider)?.latitude, 24.8);
    expect(find.text('تم تحديد موقعك'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'search selection commits its city and neighborhood and updates origin',
    (tester) async {
      final container = await launch(tester);
      await tester.enterText(find.byType(TextField), 'الدمام');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'الدمام'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد الموقع'));
      await tester.pumpAndSettle();
      expect(container.read(locationProvider).label, 'الدمام، الشاطئ');
      expect(container.read(locationPointProvider)?.latitude, 26.4);
    },
  );
  testWidgets('leaving picker discards draft location', (tester) async {
    final container = await launch(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(container.read(locationPointProvider), isNull);
  });

  testWidgets(
    'place autocomplete debounces typing and keeps the keyboard focused',
    (tester) async {
      final places = PickerPlaces();
      await launch(tester, places: places);
      await tester.enterText(find.byType(TextField), 'برج');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(find.byType(TextField), 'برج المملكة');
      await tester.pump(const Duration(milliseconds: 349));
      expect(places.queries, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(places.queries, ['برج المملكة']);
      expect(find.text('برج المملكة'), findsNWidgets(2));
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text('السعودية'), findsNothing);
      expect(places.queries, hasLength(1));
    },
  );

  testWidgets('clearing a query discards its late response', (tester) async {
    final places = PickerPlaces();
    places.pending['برج'] = Completer<List<PlaceSuggestion>>();
    await launch(tester, places: places);
    await tester.enterText(find.byType(TextField), 'برج');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(find.byType(TextField), '');
    places.pending['برج']!.complete([
      const PlaceSuggestion(id: 'old', title: 'نتيجة قديمة'),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('نتيجة قديمة'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('empty Saudi results and network failures are recoverable', (
    tester,
  ) async {
    final places = PickerPlaces();
    await launch(tester, places: places);
    await tester.enterText(find.byType(TextField), 'غير موجود');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(
      find.text('لم نجد هذا المكان في السعودية. جرّب اسمًا آخر.'),
      findsOneWidget,
    );
    places.fail = true;
    await tester.enterText(find.byType(TextField), 'برج');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر البحث عن الأماكن. أعد المحاولة.'), findsOneWidget);
    places.fail = false;
    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    expect(find.text('السعودية'), findsOneWidget);
  });
}
