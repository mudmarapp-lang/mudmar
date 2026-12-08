import 'package:mudmar_app/core/location/location_service.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';

Map<String, dynamic> place(int id, {int? price = 299}) => {
  'id': id,
  'name': 'مكان $id',
  'city': 'الرياض',
  'district': 'الياسمين',
  'category': {'name': 'أندية رياضية'},
  'images': [
    {'path': 'other.png', 'is_cover': false, 'sort_order': 0},
    {'path': 'demo/gym.png', 'is_cover': true, 'sort_order': 1},
  ],
  'packages': [
    if (price != null)
      {
        'price_riyal': price,
        'is_active': true,
        'benefit_type': 'period_access',
        'validity_days': 30,
      },
  ],
  'amenities': [
    {'name': 'مسبح'},
  ],
  'opening_hours': [
    {'weekday': 2, 'opens_at': '08:00:00', 'closes_at': '23:00:00'},
  ],
};
http.Response jsonResponse(Object data, [int code = 200]) => http.Response(
  jsonEncode(data),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
void main() {
  ApiVenueRepository repository(http.Client client) => ApiVenueRepository(
    client: client,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
    now: () => DateTime.utc(2026, 12, 8, 12),
  );
  test(
    'closest sort orders all pages by distance and puts unknown distances last',
    () async {
      final repo = repository(
        MockClient((request) async {
          if (request.url.path.endsWith('/places')) {
            expect(request.url.queryParameters['latitude'], '24.8');
            expect(request.url.queryParameters['radius_km'], isNull);
            return jsonResponse({
              'data': request.url.queryParameters['page'] == '1'
                  ? [
                      {'id': 1, 'distance_km': 10},
                      {'id': 2},
                    ]
                  : [
                      {'id': 3, 'distance_km': 0},
                      {'id': 4, 'distance_km': 2.4},
                    ],
              'last_page': 2,
            });
          }
          return jsonResponse(place(int.parse(request.url.pathSegments.last)));
        }),
      );
      final result = await repo.search(
        const VenueQuery(
          sort: VenueSort.distance,
          origin: GeoPoint(24.8, 46.6),
        ),
      );
      expect(result.map((venue) => venue.id), ['3', '4', '1', '2']);
      expect(result.map((venue) => venue.distance), [0, 2.4, 10, null]);
    },
  );
  test(
    'maps cover, SAR price, amenities and Riyadh opening hours from API',
    () async {
      final repo = repository(
        MockClient(
          (request) async => request.url.path.endsWith('/places')
              ? jsonResponse({
                  'data': [
                    {'id': 1},
                  ],
                  'last_page': 1,
                })
              : jsonResponse(place(1)),
        ),
      );
      final venue = (await repo.search(const VenueQuery())).single;
      expect(venue.name, 'مكان 1');
      expect(venue.image, 'http://127.0.0.1:8000/storage/demo/gym.png');
      expect(venue.price, 299);
      expect(venue.priceUnit, 'شهر');
      expect(venue.amenities, ['مسبح']);
      expect(venue.openNow, isTrue);
      expect(venue.rating, isNull);
      expect(venue.distance, isNull);
    },
  );
  test(
    'uses API category ids and search parameters and loads every page',
    () async {
      final requests = <Uri>[];
      final repo = repository(
        MockClient((request) async {
          requests.add(request.url);
          if (request.url.path.endsWith('/categories')) {
            return jsonResponse([
              {'id': 7, 'name': 'أندية رياضية', 'slug': 'gym'},
            ]);
          }
          if (request.url.path.endsWith('/places')) {
            final page = int.parse(request.url.queryParameters['page']!);
            expect(request.url.queryParameters['category_id'], '7');
            expect(request.url.queryParameters['search'], 'مكان');
            return jsonResponse({
              'data': [
                {'id': page},
              ],
              'last_page': 2,
            });
          }
          return jsonResponse(
            place(
              int.parse(request.url.pathSegments.last),
              price: request.url.pathSegments.last == '1' ? 500 : 200,
            ),
          );
        }),
      );
      final result = await repo.search(
        const VenueQuery(
          category: 'أندية رياضية',
          text: ' مكان ',
          sort: VenueSort.price,
        ),
      );
      expect(result.map((v) => v.price), [200, 500]);
      expect(requests.where((u) => u.path.endsWith('/places')), hasLength(2));
    },
  );
  test('does not fabricate missing prices or photos', () async {
    final row = place(1, price: null)..['images'] = [];
    final repo = repository(
      MockClient(
        (request) async => request.url.path.endsWith('/places')
            ? jsonResponse({
                'data': [
                  {'id': 1},
                ],
                'last_page': 1,
              })
            : jsonResponse(row),
      ),
    );
    final venue = (await repo.search(const VenueQuery())).single;
    expect(venue.price, isNull);
    expect(venue.priceLabel, 'السعر غير متاح');
    expect(venue.image, isEmpty);
  });
  test(
    'API failure is surfaced without fixture fallback and can recover',
    () async {
      var failed = true;
      final repo = repository(
        MockClient(
          (request) async => failed
              ? jsonResponse({}, 503)
              : jsonResponse({'data': [], 'last_page': 1}),
        ),
      );
      await expectLater(
        repo.search(const VenueQuery()),
        throwsA(isA<CatalogException>()),
      );
      failed = false;
      expect(await repo.search(const VenueQuery()), isEmpty);
    },
  );
  test('failed category request can be retried', () async {
    var count = 0;
    final repo = repository(
      MockClient(
        (request) async => ++count == 1
            ? jsonResponse({}, 500)
            : jsonResponse([
                {'id': 1, 'name': 'أندية رياضية', 'slug': 'gym'},
              ]),
      ),
    );
    await expectLater(repo.categories(), throwsA(isA<CatalogException>()));
    expect((await repo.categories()).single.id, '1');
  });
  test(
    'sends GPS coordinates and maps fresh API distances over cached details',
    () async {
      var distance = 1.25;
      final repo = repository(
        MockClient((request) async {
          if (request.url.path.endsWith('/places')) {
            expect(request.url.queryParameters['latitude'], '24.8');
            expect(request.url.queryParameters['longitude'], '46.6');
            expect(request.url.queryParameters['radius_km'], '5.0');
            return jsonResponse({
              'data': [
                {'id': 1, 'distance_km': distance},
              ],
              'last_page': 1,
            });
          }
          return jsonResponse(place(1));
        }),
      );
      const query = VenueQuery(
        origin: GeoPoint(24.8, 46.6),
        nearby: true,
        radius: 5,
      );
      expect((await repo.search(query)).single.distance, 1.25);
      distance = 2.5;
      expect((await repo.search(query)).single.distance, 2.5);
    },
  );
  test(
    'maps aggregate rating/count and refreshes them over cached details',
    () async {
      var rating = 4.5;
      var count = 12;
      final repo = repository(
        MockClient(
          (request) async => request.url.path.endsWith('/places')
              ? jsonResponse({
                  'data': [
                    {
                      'id': 1,
                      'aggregate_rating': rating,
                      'review_count': count,
                    },
                  ],
                  'last_page': 1,
                })
              : jsonResponse({
                  ...place(1),
                  'aggregate_rating': 1.0,
                  'review_count': 1,
                }),
        ),
      );
      final first = (await repo.search(const VenueQuery())).single;
      expect(first.rating, 4.5);
      expect(first.reviewCount, 12);
      rating = 4.7;
      count = 13;
      final updated = (await repo.search(const VenueQuery())).single;
      expect(updated.rating, 4.7);
      expect(updated.reviewCount, 13);
    },
  );
  test(
    'highest rated sorting uses API averages with unrated venues last',
    () async {
      final stats = [(1, null, 0), (2, 4.0, 3), (3, 4.8, 8)];
      final repo = repository(
        MockClient(
          (request) async => request.url.path.endsWith('/places')
              ? jsonResponse({
                  'data': [
                    for (final stat in stats)
                      {
                        'id': stat.$1,
                        'aggregate_rating': stat.$2,
                        'review_count': stat.$3,
                      },
                  ],
                  'last_page': 1,
                })
              : jsonResponse(place(int.parse(request.url.pathSegments.last))),
        ),
      );
      final result = await repo.search(
        const VenueQuery(sort: VenueSort.rating),
      );
      expect(result.map((venue) => venue.id), ['3', '2', '1']);
      expect(result.last.rating, isNull);
      expect(result.last.reviewCount, 0);
    },
  );
  test(
    'local API serves catalog and referenced cover image',
    () async {
      final client = http.Client();
      addTearDown(client.close);
      final repo = repository(client);
      expect(await repo.categories(), isNotEmpty);
      final venues = await repo.search(const VenueQuery());
      expect(venues, isNotEmpty);
      expect(venues.every((v) => !v.id.startsWith('venue-')), isTrue);
      final image = venues.firstWhere((v) => v.image.isNotEmpty).image;
      expect((await client.get(Uri.parse(image))).statusCode, 200);
    },
    skip: !const bool.fromEnvironment('LIVE_API_TEST'),
  );
}
