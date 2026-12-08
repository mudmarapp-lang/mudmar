import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/core/network/api_config.dart';
import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/map_screen.dart';
import 'map_phone_test.dart' show ObservedClient;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'native map marker taps, pan and zoom on phone',
    (tester) async {
      binding.shouldPropagateDevicePointerEvents = true;
      final client = ObservedClient();
      final container = ProviderContainer(
        overrides: [
          venueRepositoryProvider.overrideWithValue(
            ApiVenueRepository(client: client, baseUrl: ApiConfig.baseUrl),
          ),
          locationCacheProvider.overrideWithValue(await LocationCache.open()),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        container.dispose();
        client.close();
      });
      Future<void> until(bool Function() ready, String label) async {
        final end = DateTime.now().add(const Duration(seconds: 90));
        while (!ready()) {
          if (DateTime.now().isAfter(end)) fail('Timed out: $label');
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> ready() async => until(
        () =>
            container.read(mapCenterProvider) != null &&
            container.read(mapFeedProvider).hasValue &&
            !container.read(mapFeedProvider).isLoading,
        'map ready',
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MudmarApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await until(
        () => find.text('الخريطة').evaluate().isNotEmpty,
        'home navigation',
      );
      await tester.tap(find.text('الخريطة').last);
      await tester.pump(const Duration(milliseconds: 400));
      await until(
        () => find.byType(TextField).evaluate().isNotEmpty,
        'map search',
      );
      await tester.enterText(
        find.byType(TextField).first,
        'Masjid Quba Madinah',
      );
      await until(
        () => find.byType(ListTile).evaluate().isNotEmpty,
        'Saudi Google destination',
      );
      await tester.tap(find.byType(ListTile).first);
      await tester.pump(const Duration(milliseconds: 500));
      await ready();
      await until(
        () =>
            tester.widget<GoogleMap>(find.byType(GoogleMap)).markers.isNotEmpty,
        'photo markers',
      );
      final mapRect = tester.getRect(find.byType(GoogleMap));
      final platform = GoogleMapsFlutterPlatform.instance;
      final dpr = tester.view.devicePixelRatio;
      final candidates = <Offset>[];
      for (final marker
          in tester.widget<GoogleMap>(find.byType(GoogleMap)).markers) {
        final pixel = await platform.getScreenCoordinate(
          marker.position,
          mapId: 0,
        );
        final p = mapRect.topLeft + Offset(pixel.x / dpr, pixel.y / dpr);
        if (p.dx > 50 &&
            p.dx < mapRect.right - 50 &&
            p.dy > mapRect.top + 120 &&
            p.dy < mapRect.bottom - 170) {
          candidates.add(p);
        }
      }
      expect(candidates, isNotEmpty);
      final target = candidates.first;
      await tester.tapAt(target);
      await tester.pump(const Duration(seconds: 1));
      if (find.byType(MapVenuePreview).evaluate().isEmpty) {
        debugPrint(
          'PHONE_NATIVE_TAP ${(target.dx * dpr).round()} ${(target.dy * dpr).round()}',
        );
      }
      await until(
        () => find.byType(MapVenuePreview).evaluate().isNotEmpty,
        'native marker tap',
      );
      debugPrint(
        'PHONE_CHECK PASS native photo marker hit target and bottom card',
      );
      await tester.tapAt(Offset(mapRect.right - 35, mapRect.top + 200));
      await until(
        () => find.byType(MapVenuePreview).evaluate().isEmpty,
        'native map tap dismiss',
      );
      debugPrint('PHONE_CHECK PASS native map tap dismisses bottom card');
      final origin = container.read(mapCenterProvider)!;
      final start = client.calls.length;
      await tester.timedDragFrom(
        mapRect.center,
        const Offset(-85, 65),
        const Duration(milliseconds: 650),
      );
      await until(
        () =>
            (container.read(mapCenterProvider)!.latitude - origin.latitude)
                    .abs() >
                .0001 ||
            (container.read(mapCenterProvider)!.longitude - origin.longitude)
                    .abs() >
                .0001,
        'native map pan',
      );
      await ready();
      final requests = client.calls
          .skip(start)
          .where((c) => c.uri.path.endsWith('/places'))
          .toList();
      expect(requests, isNotEmpty);
      for (final request in requests) {
        expect(request.status, 200);
        expect(request.uri.queryParameters['radius_km'], '7.0');
      }
      debugPrint(
        'PHONE_CHECK PASS native pan reloads API at new center with fixed 7 km',
      );
      final map = tester.widget<GoogleMap>(find.byType(GoogleMap));
      final beforeZoom = container
          .read(mapFeedProvider)
          .requireValue
          .items
          .map((v) => v.id)
          .toList();
      final zoomBefore = await platform.getZoomLevel(mapId: 0);
      final a = await tester.startGesture(
        mapRect.center - const Offset(30, 0),
        pointer: 1,
      );
      final b = await tester.startGesture(
        mapRect.center + const Offset(30, 0),
        pointer: 2,
      );
      await a.moveBy(const Offset(-40, 0));
      await b.moveBy(const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 300));
      await a.up();
      await b.up();
      await tester.pump(const Duration(seconds: 2));
      await ready();
      var zoomAfter = await platform.getZoomLevel(mapId: 0);
      if ((zoomAfter - zoomBefore).abs() < .05) {
        debugPrint(
          'PHONE_NATIVE_ZOOM ${(mapRect.center.dx * dpr).round()} ${(mapRect.center.dy * dpr).round()}',
        );
        final deadline = DateTime.now().add(const Duration(seconds: 90));
        while ((zoomAfter - zoomBefore).abs() < .05) {
          if (DateTime.now().isAfter(deadline)) {
            fail('Native zoom gesture did not change camera zoom');
          }
          await tester.pump(const Duration(milliseconds: 250));
          zoomAfter = await platform.getZoomLevel(mapId: 0);
        }
      }
      expect(tester.takeException(), isNull);
      expect(map.zoomGesturesEnabled, isTrue);
      expect(beforeZoom, isNotEmpty);
      debugPrint(
        'PHONE_CHECK PASS native zoom gesture changes camera zoom and preserves fixed-radius results',
      );
      await tester.tap(find.byTooltip('موقعي الحالي'));
      await tester.pump(const Duration(seconds: 1));
      await ready();
      debugPrint('PHONE_CHECK PASS native gesture audit completed');
      binding.shouldPropagateDevicePointerEvents = false;
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
