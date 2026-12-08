import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mudmar_app/core/location/location_service.dart';

class PermissionPlatform extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestedPermission = LocationPermission.whileInUse;
  int prompts = 0, fixes = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    ++prompts;
    return requestedPermission;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    ++fixes;
    return Position(
      latitude: 24.8,
      longitude: 46.6,
      timestamp: DateTime.now(),
      accuracy: 1,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  late PermissionPlatform platform;
  late GeolocatorPlatform previous;
  setUp(() {
    previous = GeolocatorPlatform.instance;
    platform = PermissionPlatform();
    GeolocatorPlatform.instance = platform;
  });
  tearDown(() => GeolocatorPlatform.instance = previous);

  test('existing permission fetches GPS without a permission prompt', () async {
    expect((await GpsLocationService().current()).latitude, 24.8);
    expect(platform.prompts, 0);
    expect(platform.fixes, 1);
  });
  test('missing permission prompts then fetches GPS when granted', () async {
    platform.permission = LocationPermission.denied;
    await GpsLocationService().current();
    expect(platform.prompts, 1);
    expect(platform.fixes, 1);
  });
  test('denying the permission prompt never fetches GPS', () async {
    platform.permission = LocationPermission.denied;
    platform.requestedPermission = LocationPermission.denied;
    await expectLater(
      GpsLocationService().current(),
      throwsA(
        isA<LocationFailure>().having(
          (failure) => failure.problem,
          'problem',
          LocationProblem.denied,
        ),
      ),
    );
    expect(platform.prompts, 1);
    expect(platform.fixes, 0);
  });
  test('permanent denial does not repeatedly prompt or fetch GPS', () async {
    platform.permission = LocationPermission.deniedForever;
    await expectLater(
      GpsLocationService().current(),
      throwsA(
        isA<LocationFailure>().having(
          (failure) => failure.problem,
          'problem',
          LocationProblem.deniedForever,
        ),
      ),
    );
    expect(platform.prompts, 0);
    expect(platform.fixes, 0);
  });
}
