import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import '../../support/demo_venue_repository.dart';
import 'package:mudmar_app/l10n/localization.dart';

final testL10n = lookupAppLocalizations(const Locale('ar'));

class TestLocationService implements LocationService {
  GeoPoint point = const GeoPoint(24.8, 46.6);
  LocationFailure? failure;
  @override
  Future<GeoPoint> current() async {
    if (failure != null) throw failure!;
    return point;
  }

  @override
  Future<bool> openSettings({required bool app}) async => true;
}

void main() {
  test('current location shows city and neighborhood without the landmark', () {
    const address = AreaAddress(
      city: 'الرياض',
      neighborhood: 'العليا',
      placeName: 'برج المملكة',
    );
    const state = LocationState(point: GeoPoint(24.7, 46.6), address: address);
    expect(state.label(testL10n), 'الرياض · العليا');
    expect(address.label, 'برج المملكة · الرياض · العليا');
  });
  test(
    'GPS state updates all dependent catalogs and preserves previous fix on failure',
    () async {
      final service = TestLocationService();
      final container = ProviderContainer(
        overrides: [
          locationServiceProvider.overrideWithValue(service),
          venueRepositoryProvider.overrideWithValue(DemoVenueRepository()),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(locationPointProvider), isNull);
      expect(await container.read(nearbyVenuesProvider.future), isEmpty);
      await container.read(locationProvider.notifier).locate();
      expect(container.read(locationPointProvider)?.latitude, 24.8);
      expect(await container.read(nearbyVenuesProvider.future), isNotEmpty);
      service.point = const GeoPoint(25, 47);
      await container.read(locationProvider.notifier).locate();
      expect(container.read(locationPointProvider)?.latitude, 25);
      service.failure = const LocationFailure(LocationProblem.disabled);
      await container.read(locationProvider.notifier).locate();
      expect(container.read(locationPointProvider)?.latitude, 25);
      expect(
        container.read(locationProvider).failure?.problem,
        LocationProblem.disabled,
      );
    },
  );
  for (final problem in LocationProblem.values) {
    test('handles ${problem.name} without inventing a position', () async {
      final service = TestLocationService()..failure = LocationFailure(problem);
      final container = ProviderContainer(
        overrides: [locationServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);
      await container.read(locationProvider.notifier).locate();
      expect(container.read(locationPointProvider), isNull);
      expect(container.read(locationProvider).loading, isFalse);
      expect(container.read(locationProvider).failure?.problem, problem);
    });
  }
}
