import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import '../../support/demo_venue_repository.dart';
import 'package:mudmar_app/l10n/localization.dart';

final testL10n = lookupAppLocalizations(const Locale('ar'));

class StartupGps implements LocationService {
  int calls = 0;
  LocationFailure? failure;
  Completer<GeoPoint>? pending;
  @override
  Future<GeoPoint> current() async {
    ++calls;
    if (failure != null) throw failure!;
    return pending?.future ?? Future.value(const GeoPoint(24.8, 46.6));
  }

  @override
  Future<bool> openSettings({required bool app}) async => true;
}

class StartupAddress implements AddressService {
  @override
  Future<AreaAddress> reverse(GeoPoint point) async =>
      const AreaAddress(city: 'الرياض', neighborhood: 'الياسمين');
  @override
  Future<List<ResolvedLocation>> search(String text) async => [];
}

void main() {
  Future<ProviderContainer> launch(
    WidgetTester tester,
    StartupGps gps, {
    LocationCache? cache,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        locationServiceProvider.overrideWithValue(gps),
        locationCacheProvider.overrideWithValue(cache ?? LocationCache()),
        addressServiceProvider.overrideWithValue(StartupAddress()),
        venueRepositoryProvider.overrideWithValue(DemoVenueRepository()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MudmarApp()),
    );
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
    return container;
  }

  testWidgets(
    'startup resolves GPS and shows the area without opening the picker',
    (tester) async {
      final gps = StartupGps();
      final container = await launch(tester, gps);
      await tester.pump(const Duration(milliseconds: 100));
      expect(gps.calls, 1);
      expect(
        container.read(locationProvider).label(testL10n),
        'الرياض · الياسمين',
      );
      expect(find.text('الرياض · الياسمين'), findsOneWidget);
      expect(find.text('حدد موقعك'), findsNothing);
      container.read(routerProvider).push('/search');
      await tester.pump(const Duration(milliseconds: 400));
      container.read(routerProvider).pop();
      await tester.pump(const Duration(milliseconds: 400));
      expect(gps.calls, 1);
    },
  );

  testWidgets('resuming the app refreshes GPS after the cached fix expires', (
    tester,
  ) async {
    final gps = StartupGps();
    var clock = DateTime(2026, 12, 15, 12);
    await launch(tester, gps, cache: LocationCache(now: () => clock));
    final before = gps.calls;
    clock = clock.add(LocationCache.maxAge);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(gps.calls, before + 1);
  });

  for (final problem in [
    LocationProblem.denied,
    LocationProblem.deniedForever,
    LocationProblem.disabled,
  ]) {
    testWidgets('startup ${problem.name} leaves discovery usable', (
      tester,
    ) async {
      final gps = StartupGps()..failure = LocationFailure(problem);
      final container = await launch(tester, gps);
      expect(gps.calls, 1);
      expect(container.read(locationPointProvider), isNull);
      expect(container.read(locationProvider).failure?.problem, problem);
      expect(find.text('حدد موقعك الحالي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('late startup GPS does not overwrite a manually selected place', (
    tester,
  ) async {
    final gps = StartupGps()..pending = Completer<GeoPoint>();
    final container = await launch(tester, gps);
    container
        .read(locationProvider.notifier)
        .selectLocation(
          const ResolvedLocation(
            GeoPoint(26.4, 50.1),
            AreaAddress(city: 'الدمام'),
          ),
        );
    gps.pending!.complete(const GeoPoint(24.8, 46.6));
    await tester.pump();
    expect(container.read(locationProvider).label(testL10n), 'الدمام');
    expect(container.read(locationPointProvider)?.latitude, 26.4);
  });
}
