import 'package:flutter/services.dart';
import 'address_service.dart';
import 'location_service.dart';

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.id,
    required this.title,
    this.subtitle = '',
  });
  final String id, title, subtitle;
}

abstract interface class PlaceSearchService {
  Future<List<PlaceSuggestion>> search(String query);
  Future<ResolvedLocation> resolve(PlaceSuggestion suggestion);
  Future<void> endSession();
}

class NativePlaceSearchService implements PlaceSearchService {
  NativePlaceSearchService({this.languageCode = 'ar'});
  final String languageCode;
  static const _channel = MethodChannel('sa.mudmar/places');

  @override
  Future<List<PlaceSuggestion>> search(String query) async {
    final results = await _channel
        .invokeListMethod<dynamic>('search', {
          'query': query.trim(),
          'language': languageCode,
        })
        .timeout(const Duration(seconds: 10));
    return [
      for (final item in results ?? [])
        PlaceSuggestion(
          id: item['id'] as String,
          title: item['title'] as String,
          subtitle: item['subtitle'] as String? ?? '',
        ),
    ];
  }

  @override
  Future<ResolvedLocation> resolve(PlaceSuggestion suggestion) async {
    final place = await _channel
        .invokeMapMethod<String, dynamic>('resolve', {
          'id': suggestion.id,
          'language': languageCode,
        })
        .timeout(const Duration(seconds: 10));
    if (place == null || place['countryCode'] != 'SA') {
      throw StateError('Place must be in Saudi Arabia');
    }
    return ResolvedLocation(
      GeoPoint(
        (place['latitude'] as num).toDouble(),
        (place['longitude'] as num).toDouble(),
      ),
      AreaAddress(
        city: place['city'] as String? ?? '',
        neighborhood: place['neighborhood'] as String? ?? '',
        placeName: suggestion.title,
      ),
    );
  }

  @override
  Future<void> endSession() async {
    await _channel.invokeMethod<void>('endSession');
  }
}
