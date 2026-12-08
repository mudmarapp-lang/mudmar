import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'location_service.dart';

class AreaAddress {
  const AreaAddress({
    this.city = '',
    this.neighborhood = '',
    this.placeName = '',
  });
  final String city, neighborhood, placeName;
  bool get isEmpty => city.isEmpty && neighborhood.isEmpty && placeName.isEmpty;
  String get areaLabel => [
    city,
    if (neighborhood != city) neighborhood,
  ].where((value) => value.isNotEmpty).join(' · ');
  String get label => [
    placeName,
    if (city != placeName) city,
    if (neighborhood != city && neighborhood != placeName) neighborhood,
  ].where((value) => value.isNotEmpty).join(' · ');
  factory AreaAddress.fromPlacemark(geo.Placemark place) => AreaAddress(
    city:
        (place.locality?.trim().isNotEmpty == true
                ? place.locality
                : place.subAdministrativeArea)
            ?.trim() ??
        '',
    neighborhood: place.subLocality?.trim() ?? '',
  );
}

class ResolvedLocation {
  const ResolvedLocation(this.point, this.address);
  final GeoPoint point;
  final AreaAddress address;
}

abstract interface class AddressService {
  Future<AreaAddress> reverse(GeoPoint point);
  Future<List<ResolvedLocation>> search(String text);
}

class NativeAddressService implements AddressService {
  NativeAddressService({this.locale = const Locale('ar')});
  final Locale locale;
  @override
  Future<AreaAddress> reverse(GeoPoint point) async {
    final places = await geo.Geocoding(locale: locale)
        .placemarkFromCoordinates(point.latitude, point.longitude)
        .timeout(const Duration(seconds: 10));
    for (final place in places) {
      final address = AreaAddress.fromPlacemark(place);
      if (!address.isEmpty) return address;
    }
    throw StateError('No city or neighborhood returned');
  }

  @override
  Future<List<ResolvedLocation>> search(String text) async {
    final locations = await geo.Geocoding(
      locale: locale,
    ).locationFromAddress(text).timeout(const Duration(seconds: 10));
    final result = <ResolvedLocation>[];
    for (final location in locations.take(5)) {
      final point = GeoPoint(location.latitude, location.longitude);
      try {
        result.add(ResolvedLocation(point, await reverse(point)));
      } catch (_) {
        /* Skip unnamed results. */
      }
    }
    return result;
  }
}
