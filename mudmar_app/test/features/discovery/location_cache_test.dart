import 'package:flutter/widgets.dart' show Locale;
import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import '../../support/demo_venue_repository.dart';
import 'package:mudmar_app/l10n/localization.dart';

final testL10n = lookupAppLocalizations(const Locale('ar'));

class PendingGps implements LocationService {
  final fix = Completer<GeoPoint>();
  int calls = 0;
  @override
  Future<GeoPoint> current() {
    ++calls;
    return fix.future;
  }

  @override
  Future<bool> openSettings({required bool app}) async => true;
}

class RecordingCatalog extends DemoVenueRepository {
  final origins = <GeoPoint?>[];
  @override
  Future<List<Venue>> search(VenueQuery query) {
    origins.add(query.origin);
    return super.search(query);
  }
}

class PendingAddress implements AddressService {
  final address = Completer<AreaAddress>();
  @override
  Future<AreaAddress> reverse(GeoPoint point) => address.future;
  @override
  Future<List<ResolvedLocation>> search(String text) async => [];
}

void main() {
  const previous = ResolvedLocation(
    GeoPoint(24.8, 46.6, accuracy: 5),
    AreaAddress(city: 'الرياض', neighborhood: 'الياسمين', placeName: 'معلم'),
  );

  test(
    'cached coordinates and area survive restart without landmark names',
    () async {
      String? persisted;
      final cache = LocationCache(persist: (value) async => persisted = value);
      await cache.save(previous);
      final restored = LocationCache(encoded: persisted).lastKnown!;
      expect(restored.point.latitude, 24.8);
      expect(restored.point.longitude, 46.6);
      expect(restored.point.accuracy, 5);
      expect(restored.address.label, 'الرياض · الياسمين');
      expect(persisted, isNot(contains('معلم')));
    },
  );

  test('automatic refresh reuses persisted fix until 30 minutes old', () async {
    var now = DateTime.utc(2026, 12, 9);
    String? encoded;
    final cache = LocationCache(
      now: () => now,
      persist: (value) async => encoded = value,
    );
    await cache.save(previous);
    now = now.add(const Duration(minutes: 29, seconds: 59));
    final restored = LocationCache(encoded: encoded, now: () => now);
    final gps = PendingGps();
    final container = ProviderContainer(
      overrides: [
        locationCacheProvider.overrideWithValue(restored),
        locationServiceProvider.overrideWithValue(gps),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(locationProvider.notifier);
    final initialState = container.read(locationProvider);
    await controller.locate(preserveSelection: true);
    expect(gps.calls, 0);
    expect(identical(container.read(locationProvider), initialState), isTrue);

    now = now.add(const Duration(seconds: 1));
    final refresh = controller.locate(preserveSelection: true);
    expect(gps.calls, 1);
    gps.fix.completeError(const LocationFailure(LocationProblem.unavailable));
    await refresh;
    expect(container.read(locationPointProvider)!.latitude, 24.8);
    expect(restored.isFresh, isFalse);
  });

  test('legacy cache remains usable but requires automatic refresh', () {
    final cache = LocationCache(
      encoded: jsonEncode({'latitude': 24.8, 'longitude': 46.6}),
    );
    expect(cache.lastKnown, isNotNull);
    expect(cache.isFresh, isFalse);
  });

  test('ignores corrupt or out-of-range cached coordinates', () {
    for (final data in [
      'bad json',
      '{}',
      '{"latitude":91,"longitude":46}',
      '{"latitude":24,"longitude":181}',
    ]) {
      expect(LocationCache(encoded: data).lastKnown, isNull);
    }
  });

  test('serialized writes keep the newest saved position', () async {
    final first = Completer<void>();
    final writes = <String>[];
    final cache = LocationCache(
      persist: (value) async {
        if (writes.isEmpty) await first.future;
        writes.add(value);
      },
    );
    final old = cache.save(previous);
    final recent = cache.save(
      const ResolvedLocation(GeoPoint(26.4, 50.1), AreaAddress(city: 'الدمام')),
    );
    expect(cache.lastKnown!.point.latitude, 26.4);
    first.complete();
    await Future.wait([old, recent]);
    expect(jsonDecode(writes.last)['latitude'], 26.4);
  });

  test(
    'all catalogs use cache while GPS refreshes and update before geocoding completes',
    () async {
      final cache = LocationCache();
      await cache.save(previous);
      final gps = PendingGps();
      final address = PendingAddress();
      final repository = RecordingCatalog();
      final container = ProviderContainer(
        overrides: [
          locationCacheProvider.overrideWithValue(cache),
          locationServiceProvider.overrideWithValue(gps),
          addressServiceProvider.overrideWithValue(address),
          venueRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final subscriptions = [
        container.listen(discoveryVenuesProvider, (_, _) {}),
        container.listen(venuesProvider, (_, _) {}),
        container.listen(nearbyVenuesProvider, (_, _) {}),
      ];
      addTearDown(() {
        for (final subscription in subscriptions) {
          subscription.close();
        }
      });
      expect(repository.origins, hasLength(3));
      expect(
        repository.origins.every((point) => point!.latitude == 24.8),
        isTrue,
      );
      final controller = container.read(locationProvider.notifier);
      final refresh = controller.locate();
      await controller.locate();
      expect(gps.calls, 1);
      expect(
        container.read(locationProvider).label(testL10n),
        'الرياض · الياسمين',
      );
      gps.fix.complete(const GeoPoint(26.4, 50.1));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(locationPointProvider)!.latitude, 26.4);
      await Future.wait([
        container.read(discoveryVenuesProvider.future),
        container.read(venuesProvider.future),
        container.read(nearbyVenuesProvider.future),
      ]);
      expect(
        repository.origins.skip(3).every((point) => point!.latitude == 26.4),
        isTrue,
      );
      expect(repository.origins, hasLength(6));
      address.address.complete(const AreaAddress(city: 'الدمام'));
      await refresh;
      expect(cache.lastKnown!.address.city, 'الدمام');
    },
  );

  test('failed refresh leaves cached position usable', () async {
    final cache = LocationCache();
    await cache.save(previous);
    final gps = PendingGps();
    final container = ProviderContainer(
      overrides: [
        locationCacheProvider.overrideWithValue(cache),
        locationServiceProvider.overrideWithValue(gps),
      ],
    );
    addTearDown(container.dispose);
    final refresh = container.read(locationProvider.notifier).locate();
    gps.fix.completeError(const LocationFailure(LocationProblem.unavailable));
    await refresh;
    expect(container.read(locationPointProvider)!.latitude, 24.8);
    expect(
      container.read(locationProvider).label(testL10n),
      'الرياض · الياسمين',
    );
    expect(cache.lastKnown!.point.latitude, 24.8);
  });
  test(
    'selected search location survives restart and automatic GPS refresh',
    () async {
      String? encoded;
      final cache = LocationCache(persist: (value) async => encoded = value);
      await cache.save(previous, selected: true);
      final gps = PendingGps();
      final container = ProviderContainer(
        overrides: [
          locationCacheProvider.overrideWithValue(
            LocationCache(encoded: encoded),
          ),
          locationServiceProvider.overrideWithValue(gps),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(locationProvider.notifier)
          .locate(preserveSelection: true);
      expect(gps.calls, 0);
      expect(
        container.read(locationProvider).label(testL10n),
        'الرياض · الياسمين',
      );
    },
  );
}
