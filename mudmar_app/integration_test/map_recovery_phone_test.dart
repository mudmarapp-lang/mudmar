import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/core/location/place_search_service.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/core/network/api_config.dart';
import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/map_screen.dart';
import 'map_phone_test.dart' show ObservedClient;

class FaultableGps implements LocationService {
  final native = GpsLocationService();
  LocationProblem? failure;
  int settingsCalls = 0;
  @override
  Future<GeoPoint> current() {
    if (failure != null) return Future.error(LocationFailure(failure!));
    return native.current();
  }

  @override
  Future<bool> openSettings({required bool app}) {
    settingsCalls++;
    return native.openSettings(app: app);
  }
}

class FaultableSearch implements PlaceSearchService {
  final native = NativePlaceSearchService();
  bool fail = false;
  bool empty = false;
  @override
  Future<List<PlaceSuggestion>> search(String query) {
    if (fail) {
      return Future.error(Exception('Simulated Google transport failure'));
    }
    if (empty) return Future.value([]);
    return native.search(query);
  }

  @override
  Future<ResolvedLocation> resolve(PlaceSuggestion suggestion) =>
      native.resolve(suggestion);
  @override
  Future<void> endSession() => native.endSession();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'phone recovery actions with injected failures and real successful services',
    (tester) async {
      final client = ObservedClient();
      final gps = FaultableGps();
      final places = FaultableSearch();
      final container = ProviderContainer(
        overrides: [
          venueRepositoryProvider.overrideWithValue(
            ApiVenueRepository(client: client, baseUrl: ApiConfig.baseUrl),
          ),
          locationCacheProvider.overrideWithValue(await LocationCache.open()),
          locationServiceProvider.overrideWithValue(gps),
          placeSearchServiceProvider.overrideWithValue(places),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        container.dispose();
        client.close();
      });
      final checks = <String>[];
      void passed(String name) {
        checks.add(name);
        debugPrint('PHONE_CHECK PASS $name');
      }

      Future<void> until(bool Function() ready, String label) async {
        final end = DateTime.now().add(const Duration(seconds: 35));
        while (!ready()) {
          if (DateTime.now().isAfter(end)) fail('Timed out: $label');
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tester.pump(const Duration(milliseconds: 350));
      }

      Future<void> tap(Finder target) async {
        await tester.tap(target);
        await tester.pump(const Duration(milliseconds: 350));
      }

      Future<void> ready() async => until(
        () =>
            container.read(mapCenterProvider) != null &&
            container.read(mapFeedProvider).hasValue &&
            !container.read(mapFeedProvider).isLoading &&
            !container.read(mapFeedProvider).hasError,
        'map API',
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MudmarApp(),
        ),
      );
      await until(
        () => find.text('الخريطة').evaluate().isNotEmpty,
        'navigation',
      );
      await tap(find.text('الخريطة').last);
      await until(
        () => find.byType(TextField).evaluate().isNotEmpty,
        'Google search',
      );
      await tester.enterText(
        find.byType(TextField).first,
        'Masjid Quba Madinah',
      );
      await until(
        () => find.byType(ListTile).evaluate().isNotEmpty,
        'live Google autocomplete',
      );
      await tap(find.byType(ListTile).first);
      await ready();
      client.failPlaces = true;
      container.invalidate(mapFeedProvider);
      await until(
        () => container.read(mapFeedProvider).hasError,
        'injected API outage',
      );
      expect(find.text('تعذّر تحميل الأماكن'), findsOneWidget);
      expect(find.text('تعديل التصفية'), findsNothing);
      client.failPlaces = false;
      final beforeRetry = client.calls.length;
      await tap(find.text('إعادة المحاولة'));
      await ready();
      expect(
        client.calls
            .skip(beforeRetry)
            .any(
              (call) => call.uri.path.endsWith('/places') && call.status == 200,
            ),
        isTrue,
      );
      passed(
        'fixed API Retry button is visible, tappable and sends a real successful request',
      );
      gps.failure = LocationProblem.denied;
      await tap(find.byTooltip('موقعي الحالي'));
      await until(
        () => find.text('إعادة تحديد موقعي').evaluate().isNotEmpty,
        'GPS error after existing center',
      );
      expect(
        find.text('اسمح بالوصول إلى الموقع لعرض الأماكن القريبة'),
        findsOneWidget,
      );
      expect(container.read(mapCenterProvider), isNotNull);
      await tap(find.text('إعادة تحديد موقعي'));
      expect(find.text('إعادة تحديد موقعي'), findsOneWidget);
      passed(
        'fixed GPS failure after a loaded center exposes its retry action',
      );
      expect(tester.takeException(), isNull);
      binding.reportData = {
        'checks': checks,
        'failureMode': 'injected; successful APIs and Google are real',
      };
      debugPrint('PHONE_RECOVERY_AUDIT ${binding.reportData}');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
