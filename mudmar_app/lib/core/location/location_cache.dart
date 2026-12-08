import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'address_service.dart';
import 'location_service.dart';

/// The last usable fix is available synchronously before catalog requests start.
class LocationCache {
  LocationCache({String? encoded, this.persist})
    : _lastKnown = _decode(encoded),
      _isSelected = _selection(encoded);

  static const _key = 'last_known_location_v1';
  ResolvedLocation? _lastKnown;
  bool _isSelected;
  bool get isSelected => _isSelected;
  final Future<void> Function(String)? persist;
  Future<void> _writes = Future.value();
  ResolvedLocation? get lastKnown => _lastKnown;

  static Future<LocationCache> open() async {
    final preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {_key}),
    );
    return LocationCache(
      encoded: preferences.getString(_key),
      persist: (value) => preferences.setString(_key, value),
    );
  }

  Future<void> save(ResolvedLocation location, {bool selected = false}) {
    _lastKnown = location;
    _isSelected = selected;
    final encoded = jsonEncode({
      'latitude': location.point.latitude,
      'longitude': location.point.longitude,
      'accuracy': location.point.accuracy,
      'city': location.address.city,
      'neighborhood': location.address.neighborhood,
      'selected': selected,
    });
    // Serialize writes so a slower previous fix cannot replace a newer one.
    _writes = _writes.catchError((Object _) {}).then((_) async {
      await persist?.call(encoded);
    });
    return _writes;
  }

  static bool _selection(String? encoded) {
    try {
      return encoded != null &&
          (jsonDecode(encoded) as Map<String, dynamic>)['selected'] == true;
    } catch (_) {
      return false;
    }
  }

  static ResolvedLocation? _decode(String? encoded) {
    if (encoded == null) return null;
    try {
      final data = jsonDecode(encoded) as Map<String, dynamic>;
      final latitude = (data['latitude'] as num).toDouble();
      final longitude = (data['longitude'] as num).toDouble();
      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude.abs() > 90 ||
          longitude.abs() > 180) {
        return null;
      }
      return ResolvedLocation(
        GeoPoint(
          latitude,
          longitude,
          accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0,
        ),
        AreaAddress(
          city: data['city'] as String? ?? '',
          neighborhood: data['neighborhood'] as String? ?? '',
        ),
      );
    } catch (_) {
      return null;
    }
  }
}
