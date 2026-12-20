import 'package:flutter/widgets.dart' show Locale;
import '../../../l10n/localization.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/venue.dart';
import '../domain/place_details.dart';
import '../domain/opening_hours.dart';
import '../../../core/location/location_service.dart';

/// Laravel's published catalog. A failure is surfaced to the UI; there is no
/// fixture fallback. Details supply prices/amenities absent from the list API.
class ApiVenueRepository implements VenueRepository, PlaceDetailsRepository {
  ApiVenueRepository({
    required this.client,
    required String baseUrl,
    DateTime Function()? now,
    this.onResponse,
    this.getToken,
    this.onFavorites,
    AppLocalizations? localizations,
  }) : l10n = localizations ?? lookupAppLocalizations(const Locale('ar')),
       base = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/'),
       now = now ?? DateTime.now;
  final AppLocalizations l10n;
  final Future<String?> Function()? getToken;
  final void Function(String? token, Map<String, bool> values)? onFavorites;
  final http.Client client;
  final void Function(String path, int status)? onResponse;
  final Uri base;
  final DateTime Function() now;
  Future<List<VenueCategory>>? _categoryRequest;

  Future<void>? _cacheReset;
  int _cacheGeneration = 0;

  @override
  void clearCache() {
    _categoryRequest = null;
    _cacheGeneration++;
    final previous = _cacheReset;
    _cacheReset = () async {
      await previous;
      try {
        final preferences = await SharedPreferences.getInstance();
        final prefix = 'taxonomy.v1.${base.toString()}.';
        for (final key in preferences.getKeys().where(
          (key) => key.startsWith(prefix),
        )) {
          await preferences.remove(key);
        }
      } catch (_) {
        // Storage failures must not prevent catalog refresh.
      }
    }();
  }

  Future<dynamic> _get(String path, [Map<String, String>? parameters]) async {
    final token = await getToken?.call();
    final search = path == 'ai/search';
    final uri = base
        .resolve(path)
        .replace(queryParameters: search ? null : parameters);
    final headers = {
      'Accept': 'application/json',
      'Accept-Language': l10n.localeName,
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final response =
        await (search
                ? client.post(uri, headers: headers, body: parameters)
                : client.get(uri, headers: headers))
            .timeout(const Duration(seconds: 15));
    onResponse?.call(uri.path, response.statusCode);
    if (response.statusCode != 200) {
      throw CatalogException('Catalog HTTP ${response.statusCode}');
    }
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is Map<String, dynamic>) {
      final rows = payload['data'] is List
          ? payload['data'] as List
          : [payload];
      final values = <String, bool>{
        for (final row in rows)
          if (row is Map && row['id'] != null && row['favorited'] is bool)
            '${row['id']}': row['favorited'] as bool,
      };
      if (values.isNotEmpty) onFavorites?.call(token, values);
    }
    return payload;
  }

  /// Taxonomy survives app restarts for a week unless explicitly refreshed.
  Future<dynamic> _taxonomy(String path) async {
    await _cacheReset;
    final generation = _cacheGeneration;
    final key = 'taxonomy.v1.${base.toString()}.${l10n.localeName}.$path';
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(key);
      if (stored != null) {
        final cached = jsonDecode(stored) as Map<String, dynamic>;
        final savedAt = DateTime.fromMillisecondsSinceEpoch(
          cached['saved_at'] as int,
          isUtc: true,
        );
        final age = now().toUtc().difference(savedAt);
        if (!age.isNegative && age < const Duration(days: 7)) {
          final payload = cached['payload'] as Map<String, dynamic>;
          if (payload['data'] is List) return payload;
        }
      }
    } catch (_) {
      // Unavailable storage or malformed entries must not block API loading.
    }

    final payload = await _get(path, {'per_page': '100'});
    if (payload is! Map<String, dynamic> || payload['data'] is! List) {
      throw CatalogException('Invalid taxonomy response');
    }
    try {
      if (generation != _cacheGeneration) return payload;
      await preferences?.setString(
        key,
        jsonEncode({
          'saved_at': now().toUtc().millisecondsSinceEpoch,
          'payload': payload,
        }),
      );
    } catch (_) {
      // A successful API response remains usable when persistence fails.
    }
    return payload;
  }

  @override
  Future<List<VenueAmenity>> amenities() async {
    final payload = await _taxonomy('amenities') as Map<String, dynamic>;
    return (payload['data'] as List<dynamic>)
        .map(
          (row) => VenueAmenity(
            id: '${row['id']}',
            name: row['name'] as String,
            slug: row['slug'] as String,
            icon: row['icon'] as String?,
          ),
        )
        .toList();
  }

  @override
  Future<List<VenueCategory>> categories() =>
      _categoryRequest ??= _loadCategories();
  Future<List<VenueCategory>> _loadCategories() async {
    try {
      final payload = await _taxonomy('categories') as Map<String, dynamic>;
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
    } finally {
      _categoryRequest = null;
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
      if (query.bookingType != null) 'booking_type': query.bookingType!,
      'per_page': '$perPage',
      if (query.favoritesOnly) 'favorites_only': '1',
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
        (c) =>
            c.id == query.category ||
            c.slug == query.category ||
            c.name == query.category,
      );
      if (matches.isEmpty) return const VenuePage(items: [], total: 0);
      parameters['category_id'] = matches.first.id;
    }
    if (query.assistantSort != null) {
      parameters['sort'] = query.assistantSort!;
      if (query.slotDate != null) parameters['slot_date'] = query.slotDate!;
      if (query.slotTime != null) parameters['slot_time'] = query.slotTime!;
      if (query.slotBudget != null) {
        parameters['slot_budget'] = '${query.slotBudget}';
      }
      if (query.minutes != null) {
        parameters['duration_minutes'] = '${query.minutes}';
      }
    }
    final payload =
        await _get(
              query.assistantSort == null ? 'places' : 'ai/search',
              parameters,
            )
            as Map<String, dynamic>;
    final current = payload['current_page'] as int? ?? page;
    if (current != page) {
      throw const CatalogException('Unexpected page returned');
    }
    final rows = (payload['data'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final items = rows.map(_mapVenue).toList();
    return VenuePage(
      items: items,
      alternatives: payload['alternatives'] is Map
          ? Map<String, dynamic>.from(payload['alternatives'])
          : const {},
      watch: payload['watch'] as String?,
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
    final quotes = (row['slot_preview'] as List? ?? []).map((item) {
      final start = DateTime.parse(item['starts_at']),
          end = DateTime.parse(item['ends_at']);
      return (
        resource: PlaceResource(
          '${item['resource_id']}',
          item['resource_name'],
          [end.difference(start).inMinutes],
        ),
        slot: PlaceSlot(start, end, item['price_riyal'], true),
      );
    }).toList();
    final package = packages.firstOrNull;
    final days = package?['validity_days'];
    final periodAccess = package?['benefit_type'] == 'period_access';
    final priceUnit = package == null
        ? ''
        : periodAccess
        ? '$days'
        : 'package';
    return Venue(
      id: '${row['id']}',
      photos: images
          .map(
            (i) => PlacePhoto(
              _imageUrl(i['path'] as String),
              i['alt_text'] as String? ?? '',
            ),
          )
          .toList(),
      imageCount: row['images_count'] as int? ?? images.length,
      packageCount: row['packages_count'] as int?,
      packages: packages
          .where((p) => p['id'] != null)
          .map(PlacePackage.fromJson)
          .toList(),
      bookingType: row['booking_type'] as String? ?? 'packages',
      section: row['section'] as String? ?? 'both',
      phone: row['phone'] as String? ?? '',
      whatsapp: row['whatsapp'] as String? ?? '',
      address: row['address'] as String? ?? '',
      openingHours: (row['opening_hours'] as List<dynamic>? ?? [])
          .map((h) => OpeningPeriod.fromJson(h as Map<String, dynamic>))
          .toList(),
      reviewPreview:
          ((row['reviews'] as List<dynamic>? ?? []).firstOrNull)?['comment']
              as String? ??
          '',
      point: _point(row),
      name: row['name'] as String,
      district: row['district'] as String? ?? '',
      city: row['city'] as String? ?? '',
      category:
          (row['category'] as Map<String, dynamic>?)?['name'] as String? ?? '',
      quotes: quotes,
      price: quotes.firstOrNull?.slot.price ?? package?['price_riyal'] as int?,
      priceUnit: priceUnit,
      priceDurationDays: periodAccess ? days as int? : null,
      rating: (row['aggregate_rating'] as num?)?.toDouble(),
      reviewCount: (row['review_count'] as num?)?.toInt() ?? 0,
      description: row['description'] as String? ?? '',
      visitCount: (row['visit_count'] as num?)?.toInt() ?? 0,
      isRecommended: row['is_recommended'] == true,
      distance: (row['distance_km'] as num?)?.toDouble(),
      openNow: _isOpen(row['opening_hours'] as List<dynamic>? ?? []),
      image: path == null ? '' : _imageUrl(path),
      amenityDetails: (row['amenities'] as List<dynamic>? ?? [])
          .map(
            (a) => VenueAmenity(
              id: '${a['id'] ?? ''}',
              name: a['name'] as String,
              slug: a['slug'] as String? ?? '',
              icon: a['icon'] as String?,
            ),
          )
          .toList(),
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

  Future<DetailPage<T>> _page<T>(
    String path,
    int page,
    T Function(Map<String, dynamic>) map, [
    Map<String, String> parameters = const {},
  ]) async {
    final payload =
        await _get(path, {...parameters, 'page': '$page', 'per_page': '12'})
            as Map<String, dynamic>;
    if (payload['current_page'] != page) {
      throw const CatalogException('Unexpected detail page');
    }
    return DetailPage(
      (payload['data'] as List<dynamic>)
          .map((r) => map(r as Map<String, dynamic>))
          .toList(),
      payload['total'] as int,
      page < (payload['last_page'] as int) ? page + 1 : null,
    );
  }

  @override
  Future<DetailPage<PlacePackage>> packages(String id, {int page = 1}) => _page(
    'places/${Uri.encodeComponent(id)}/packages',
    page,
    PlacePackage.fromJson,
  );
  @override
  Future<DetailPage<PlacePhoto>> photos(String id, {int page = 1}) => _page(
    'places/${Uri.encodeComponent(id)}/images',
    page,
    (r) => PlacePhoto(
      _imageUrl(r['path'] as String),
      r['alt_text'] as String? ?? '',
    ),
  );
  @override
  Future<DetailPage<Venue>> branches(
    String id, {
    int page = 1,
    double? latitude,
    double? longitude,
  }) => _page('places/${Uri.encodeComponent(id)}/branches', page, _mapVenue, {
    if (latitude != null && longitude != null) ...{
      'latitude': '$latitude',
      'longitude': '$longitude',
    },
  });
  @override
  Future<DetailPage<PlaceResource>> resources(String id, {int page = 1}) =>
      _page(
        'places/${Uri.encodeComponent(id)}/resources',
        page,
        (r) => PlaceResource(
          '${r['id']}',
          r['name'] as String,
          (r['booking_options'] as List<dynamic>? ?? [])
              .map((o) => o['duration_minutes'] as int)
              .toList(),
        ),
      );
  @override
  Future<DetailPage<PlaceSlot>> slots(
    String resourceId,
    DateTime date,
    int duration, {
    int page = 1,
  }) => _page(
    'resources/${Uri.encodeComponent(resourceId)}/availability',
    page,
    (r) => PlaceSlot(
      DateTime.parse(r['starts_at'] as String),
      DateTime.parse(r['ends_at'] as String),
      r['price_riyal'] as int,
      r['available'] == true,
    ),
    {
      'date':
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      'duration_minutes': '$duration',
    },
  );

  String _imageUrl(String path) {
    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) return uri.toString();
    return base
        .resolve('/storage/${path.replaceFirst(RegExp(r'^/+'), '')}')
        .toString();
  }

  bool _isOpen(List<dynamic> hours) => WeeklyHours(
    hours
        .map((h) => OpeningPeriod.fromJson(h as Map<String, dynamic>))
        .toList(),
  ).isOpenAt(now());
}

class CatalogException implements Exception {
  const CatalogException(this.message);
  final String message;
  @override
  String toString() => message;
}
