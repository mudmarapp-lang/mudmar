import 'dart:convert';
import 'package:http/http.dart' as http;
import '../domain/venue.dart';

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
  final _details = <String, (DateTime, Map<String, dynamic>)>{};

  @override
  void clearCache() {
    _details.clear();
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
  Future<List<VenueCategory>> categories() =>
      _categoryRequest ??= _loadCategories();
  Future<List<VenueCategory>> _loadCategories() async {
    try {
      final rows = await _get('categories') as List<dynamic>;
      return rows
          .map(
            (row) => VenueCategory(
              id: '${row['id']}',
              name: row['name'] as String,
              slug: row['slug'] as String,
            ),
          )
          .toList();
    } catch (_) {
      _categoryRequest = null;
      rethrow;
    }
  }

  @override
  Future<List<Venue>> search(VenueQuery query) async {
    final parameters = <String, String>{};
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
      if (matches.isEmpty) return [];
      parameters['category_id'] = matches.first.id;
    }
    final rows = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final payload =
          await _get('places', {...parameters, 'page': '$page'})
              as Map<String, dynamic>;
      rows.addAll(
        (payload['data'] as List<dynamic>).cast<Map<String, dynamic>>(),
      );
      if (page >= (payload['last_page'] as int? ?? 1)) break;
      page++;
    }
    // Bound concurrent detail calls rather than issuing a request per card at
    // once. The API currently omits card prices from its paginated list.
    final venues = <Venue>[];
    for (var offset = 0; offset < rows.length; offset += 4) {
      venues.addAll(
        await Future.wait(
          rows.skip(offset).take(4).map((row) async {
            final id = '${row['id']}';
            final cached = _details[id];
            final Map<String, dynamic> detail;
            if (cached != null &&
                now().difference(cached.$1) < const Duration(seconds: 30)) {
              detail = cached.$2;
            } else {
              detail = await _get('places/$id') as Map<String, dynamic>;
              _details[id] = (now(), detail);
            }
            return _mapVenue({
              ...detail,
              'distance_km': row['distance_km'],
              if (row.containsKey('aggregate_rating'))
                'aggregate_rating': row['aggregate_rating'],
              if (row.containsKey('review_count'))
                'review_count': row['review_count'],
            });
          }),
        ),
      );
    }
    final result = venues.where((v) => !query.openNow || v.openNow).toList();
    if (query.sort == VenueSort.distance) {
      result.sort(
        (a, b) => (a.distance ?? double.infinity).compareTo(
          b.distance ?? double.infinity,
        ),
      );
    }
    if (query.sort == VenueSort.price) {
      result.sort(
        (a, b) => (a.price ?? 0x7fffffff).compareTo(b.price ?? 0x7fffffff),
      );
    }
    if (query.sort == VenueSort.rating) {
      result.sort((a, b) {
        final ratingOrder = (b.rating ?? -1).compareTo(a.rating ?? -1);
        if (ratingOrder != 0) return ratingOrder;
        return b.reviewCount.compareTo(a.reviewCount);
      });
    }
    return result;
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
      name: row['name'] as String,
      district: row['district'] as String? ?? '',
      city: row['city'] as String? ?? '',
      category:
          (row['category'] as Map<String, dynamic>?)?['name'] as String? ?? '',
      price: package?['price_riyal'] as int?,
      priceUnit: priceUnit,
      rating: (row['aggregate_rating'] as num?)?.toDouble(),
      reviewCount: (row['review_count'] as num?)?.toInt() ?? 0,
      distance: (row['distance_km'] as num?)?.toDouble(),
      openNow: _isOpen(row['opening_hours'] as List<dynamic>? ?? []),
      image: path == null ? '' : _imageUrl(path),
      amenities: (row['amenities'] as List<dynamic>? ?? [])
          .map((a) => a['name'] as String)
          .toList(),
    );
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
