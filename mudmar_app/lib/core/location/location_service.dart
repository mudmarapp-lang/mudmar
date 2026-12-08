import '../../l10n/localization.dart';
import 'package:geolocator/geolocator.dart';

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude, {this.accuracy = 0});
  final double latitude, longitude, accuracy;
}

enum LocationProblem { disabled, denied, deniedForever, unavailable }

class LocationFailure implements Exception {
  const LocationFailure(this.problem);
  final LocationProblem problem;
  String message(AppLocalizations l10n) => switch (problem) {
    LocationProblem.disabled => l10n.enableLocationServicesOnYourDeviceThen,
    LocationProblem.denied => l10n.allowLocationAccessToSeeNearbyPlaces,
    LocationProblem.deniedForever =>
      l10n.enableLocationPermissionForMudmarInApp,
    LocationProblem.unavailable => l10n.unableToFindYourLocationTryAgain,
  };
}

abstract interface class LocationService {
  Future<GeoPoint> current();
  Future<bool> openSettings({required bool app});
}

class GpsLocationService implements LocationService {
  @override
  Future<GeoPoint> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationFailure(LocationProblem.disabled);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure(LocationProblem.deniedForever);
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const LocationFailure(LocationProblem.denied);
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return GeoPoint(
        position.latitude,
        position.longitude,
        accuracy: position.accuracy,
      );
    } catch (_) {
      throw const LocationFailure(LocationProblem.unavailable);
    }
  }

  @override
  Future<bool> openSettings({required bool app}) =>
      app ? Geolocator.openAppSettings() : Geolocator.openLocationSettings();
}
