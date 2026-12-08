import 'dart:convert';
import 'package:http/http.dart' as http;
import '../domain/venue.dart';
import '../../../core/location/location_service.dart';

/// Laravel's published catalog. A failure is surfaced to the UI; there is no
/// fixture fallback. Details supply prices/amenities absent from the list API.
class ApiVenueRepository implements VenueRepository {
  ApiVenueRepository({
    required this.client,
    required String baseUrl,
    DateTime Function()? now,
    this.onResponse,
  }) : base = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/'),
       now = now ?? DateTime.now;
  final http.Client client;
  final void Function(String path, int status)? onResponse;
  final Uri base;
  final DateTime Function() now;
  Future<List<VenueCategory>>? _categoryRequest;

  @override
  void clearCache() {
    _categoryRequest = null;
  }

  Future<dynamic> _get(String path, [Map<String, String>? parameters]) async {
    final uri = base.resolve(path).replace(queryParameters: parameters);
    final response = await client
        .get(
          uri,
          headers: {'Accept': 'application/json', 'Accept-Language': 'ar'},
        )
        .timeout(const Duration(seconds: 15));
    onResponse?.call(uri.path, response.statusCode);
    if (response.statusCode != 200) {
      throw CatalogException('Catalog HTTP ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  @override
  Future<List<VenueAmenity>> amenities() async {
    final payload = await _get('amenities') as Map<String, dynamic>;
    return (payload['data'] as List<dynamic>)
        .map(
          (row) => VenueAmenity(
            id: '${row['id']}',
            name: row['name'] as String,
            slug: row['slug'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<List<VenueCategory>> categories() =>
      _categoryRequest ??= _loadCategories();
  Future<List<VenueCategory>> _loadCategories() async {
    try {
      final payload =
          await _get('categories', {'per_page': '100'}) as Map<String, dynamic>;
      final rows = payload['data'] as List<dynamic>;
      return rows
          .map(
            (row) => VenueCategory(
              id: '${row['id']}',
              name: row['name'] as String,
              slug: row['slug'] as String,
              description: row['description'] as String? ?? '',
            ),
          )
          .toList();
    } catch (_) {
      _categoryRequest = null;
      rethrow;
    }
  }

  @override
  Future<List<Venue>> search(VenueQuery query) async =>
      (await searchPage(query)).items;

  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) async {
    final parameters = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'sort': query.collection == VenueCollection.mostVisited
          ? 'visits'
          : query.sort == VenueSort.distance && query.origin == null
          ? 'rating'
          : query.sort.name,
      'open_now': query.openNow ? '1' : '0',
    };
    final filters = query.filters;
    for (final (index, amenity) in filters.amenities.indexed) {
      parameters['amenities[$index]'] = amenity;
    }
    if (filters.section != null) parameters['section'] = filters.section!;
    if (filters.minRating != null) {
      parameters['min_rating'] = '${filters.minRating}';
    }
    if (filters.minPrice != null) {
      parameters['min_price'] = '${filters.minPrice}';
    }
    if (filters.maxPrice != null) {
      parameters['max_price'] = '${filters.maxPrice}';
    }
    if (filters.durationDays != null) {
      parameters['duration_days'] = '${filters.durationDays}';
    }
    if (filters.open24Hours) parameters['open_24_hours'] = '1';
    if (query.collection == VenueCollection.recommended) {
      parameters['recommended'] = '1';
    }
    if (query.origin != null) {
      parameters['latitude'] = '${query.origin!.latitude}';
      parameters['longitude'] = '${query.origin!.longitude}';
      if (query.nearby) parameters['radius_km'] = '${query.radius}';
    }
    if (query.text.trim().isNotEmpty) parameters['search'] = query.text.trim();
    if (query.category != null) {
      final matches = (await categories()).where(
        (c) => c.name == query.category,
      );
      if (matches.isEmpty) return const VenuePage(items: [], total: 0);
      parameters['category_id'] = matches.first.id;
    }
    final payload = await _get('places', parameters) as Map<String, dynamic>;
    final current = payload['current_page'] as int? ?? page;
    if (current != page) {
      throw const CatalogException('Unexpected page returned');
    }
    final rows = (payload['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final items = rows.map(_mapVenue).toList();
    return VenuePage(
      items: items,
      total: payload['total'] as int? ?? items.length,
      nextPage: current < (payload['last_page'] as int? ?? current)
          ? current + 1
          : null,
    );
  }

  Venue _mapVenue(Map<String, dynamic> row) {
    final images = (row['images'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    images.sort(
      (a, b) => (a['sort_order'] as int? ?? 0).compareTo(
        b['sort_order'] as int? ?? 0,
      ),
    );
    final covers = images.where((image) => image['is_cover'] == true);
    final image = covers.isNotEmpty ? covers.first : images.firstOrNull;
    final path = image?['path'] as String?;
    final packages =
        (row['packages'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>()
            .where((p) => p['is_active'] == true && p['price_riyal'] is int)
            .toList()
          ..sort(
            (a, b) =>
                (a['price_riyal'] as int).compareTo(b['price_riyal'] as int),
          );
    final package = packages.firstOrNull;
    final days = package?['validity_days'];
    final priceUnit = package == null
        ? ''
        : package['benefit_type'] == 'period_access'
        ? days == 30
              ? 'شهر'
              : days == 365
              ? 'سنة'
              : '${arabicNumber(days as int)} يوم'
        : 'باقة';
    return Venue(
      id: '${row['id']}',
      point: _point(row),
      name: row['name'] as String,
      district: row['district'] as String? ?? '',
      city: row['city'] as String? ?? '',
      category:
          (row['category'] as Map<String, dynamic>?)?['name'] as String? ?? '',
      price: package?['price_riyal'] as int?,
      priceUnit: priceUnit,
      rating: (row['aggregate_rating'] as num?)?.toDouble(),
      reviewCount: (row['review_count'] as num?)?.toInt() ?? 0,
      description: row['description'] as String? ?? '',
      visitCount: (row['visit_count'] as num?)?.toInt() ?? 0,
      isRecommended: row['is_recommended'] == true,
      distance: (row['distance_km'] as num?)?.toDouble(),
      openNow: _isOpen(row['opening_hours'] as List<dynamic>? ?? []),
      image: path == null ? '' : _imageUrl(path),
      amenities: (row['amenities'] as List<dynamic>? ?? [])
          .map((a) => a['name'] as String)
          .toList(),
    );
  }

  GeoPoint? _point(Map<String, dynamic> row) {
    final lat = double.tryParse('${row['latitude']}');
    final lng = double.tryParse('${row['longitude']}');
    return lat != null &&
            lng != null &&
            lat.isFinite &&
            lng.isFinite &&
            lat.abs() <= 90 &&
            lng.abs() <= 180
        ? GeoPoint(lat, lng)
        : null;
  }

  @override
  Future<Venue> openPlace(String id) async {
    final row =
        await _get('places/${Uri.encodeComponent(id)}') as Map<String, dynamic>;
    final response = await client
        .post(
          base.resolve('places/${Uri.encodeComponent(id)}/visits'),
          headers: {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw CatalogException('Visit HTTP ${response.statusCode}');
    }
    final visit = jsonDecode(response.body) as Map<String, dynamic>;
    return _mapVenue({...row, 'visit_count': visit['visit_count']});
  }

  String _imageUrl(String path) {
    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) return uri.toString();
    return base
        .resolve('/storage/${path.replaceFirst(RegExp(r'^/+'), '')}')
        .toString();
  }

  bool _isOpen(List<dynamic> hours) {
    final riyadh = now().toUtc().add(const Duration(hours: 3));
    final minute = riyadh.hour * 60 + riyadh.minute;
    int time(String value) {
      final parts = value.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    return hours.any(
      (hour) =>
          hour['weekday'] == riyadh.weekday % 7 &&
          minute >= time(hour['opens_at'] as String) &&
          minute < time(hour['closes_at'] as String),
    );
  }
}

class CatalogException implements Exception {
  const CatalogException(this.message);
  final String message;
  @override
  String toString() => message;
}
