import 'package:flutter/widgets.dart' show Locale;
import 'package:mudmar_app/l10n/localization.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    {'id': 1, 'slug': 'pool', 'name': 'مسبح', 'icon': 'heroicon-o-sparkles'},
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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final path in ['amenities', 'categories']) {
    test(
      '$path persist for one week across repositories until expiry or refresh',
      () async {
        var clock = DateTime.utc(2026, 12, 8);
        var calls = 0;
        final client = MockClient((request) async {
          calls++;
          return jsonResponse({
            'data': [
              {'id': calls, 'name': 'Choice $calls', 'slug': 'choice'},
            ],
          });
        });
        ApiVenueRepository create({
          String locale = 'en',
          String host = 'example.com',
        }) => ApiVenueRepository(
          client: client,
          baseUrl: 'https://$host/api/v1',
          localizations: lookupAppLocalizations(Locale(locale)),
          now: () => clock,
        );
        Future<String> load(ApiVenueRepository repo) async =>
            path == 'amenities'
            ? (await repo.amenities()).single.id
            : (await repo.categories()).single.id;

        final first = create();
        expect(await load(first), '1');
        clock = clock.add(const Duration(days: 6, hours: 23));
        expect(await load(first), '1');
        expect(await load(create()), '1');
        expect(calls, 1);
        clock = clock.add(const Duration(hours: 1));
        expect(await load(first), '2');
        expect(await load(create()), '2');
        first.clearCache();
        expect(await load(first), '3');
        expect(await load(create()), '3');
        expect(await load(create(locale: 'ar')), '4');
        expect(await load(create(host: 'other.example.com')), '5');
      },
    );
  }

  ApiVenueRepository repository(http.Client client) => ApiVenueRepository(
    client: client,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
    now: () => DateTime.utc(2026, 12, 8, 12),
  );
  test('amenities request one bounded page of backend choices', () async {
    final requests = <Uri>[];
    final repo = repository(
      MockClient((request) async {
        requests.add(request.url);
        return jsonResponse({
          'data': List.generate(
            25,
            (i) => {'id': i, 'name': 'مرفق $i', 'slug': 'amenity-$i'},
          ),
        });
      }),
    );
    final amenities = await repo.amenities();
    expect(amenities, hasLength(25));
    expect(amenities.last.slug, 'amenity-24');
    expect(requests, hasLength(1));
    expect(requests.single.path, '/api/v1/amenities');
    expect(requests.single.queryParameters, {'per_page': '100'});
  });
  test(
    'map filters and coordinates survive subsequent page requests',
    () async {
      final requests = <Uri>[];
      final repo = repository(
        MockClient((request) async {
          requests.add(request.url);
          return jsonResponse({
            'data': [
              {...place(1), 'latitude': '24.8', 'longitude': '46.6'},
            ],
            'current_page': int.parse(request.url.queryParameters['page']!),
            'last_page': 2,
            'total': 2,
          });
        }),
      );
      const query = VenueQuery(
        origin: GeoPoint(24.8, 46.6),
        nearby: true,
        radius: 10,
        filters: VenueFilters(
          amenities: {'pool'},
          section: 'women',
          minRating: 4.5,
          minPrice: 100,
          maxPrice: 500,
          durationDays: 30,
          open24Hours: true,
        ),
      );
      final first = await repo.searchPage(query);
      await repo.searchPage(query, page: 2);
      expect(first.items.single.point!.latitude, 24.8);
      final second = {...requests.last.queryParameters}..remove('page');
      final initial = {...requests.first.queryParameters}..remove('page');
      expect(second, initial);
      expect(second, containsPair('amenities[0]', 'pool'));
      expect(second, containsPair('duration_days', '30'));
      expect(second, containsPair('open_24_hours', '1'));
      expect(second, containsPair('min_rating', '4.5'));
    },
  );
  test(
    'discovery feeds request admin recommendations and visit ranking',
    () async {
      final requests = <Uri>[];
      final repo = repository(
        MockClient((request) async {
          requests.add(request.url);
          return jsonResponse({
            'data': [
              {...place(1), 'visit_count': 7, 'is_recommended': true},
            ],
            'total': 1,
          });
        }),
      );
      final recommended = await repo.search(
        const VenueQuery(collection: VenueCollection.recommended),
      );
      expect(requests.last.queryParameters['recommended'], '1');
      expect(recommended.single.isRecommended, isTrue);
      expect(recommended.single.visitCount, 7);
      await repo.search(
        const VenueQuery(collection: VenueCollection.mostVisited),
      );
      expect(requests.last.queryParameters['sort'], 'visits');
      expect(requests.last.queryParameters.containsKey('recommended'), isFalse);
    },
  );

  test(
    'place opening records one visit and list fetching records none',
    () async {
      final calls = <String>[];
      final repo = repository(
        MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'POST') return jsonResponse({'visit_count': 3});
          if (request.url.path.endsWith('/places')) {
            return jsonResponse({
              'data': [place(1)],
              'total': 1,
            });
          }
          return jsonResponse({...place(1), 'description': 'وصف المكان'});
        }),
      );
      await repo.search(const VenueQuery());
      expect(calls, ['GET /api/v1/places']);
      final opened = await repo.openPlace('1');
      expect(calls, [
        'GET /api/v1/places',
        'GET /api/v1/places/1',
        'POST /api/v1/places/1/visits',
      ]);
      expect(opened.visitCount, 3);
      expect(opened.description, 'وصف المكان');
    },
  );

  test(
    'localized taxonomy keeps stable category and amenity filters on later pages',
    () async {
      for (final language in ['ar', 'en']) {
        final english = language == 'en';
        final categoryName = english ? 'Sports clubs' : 'أندية رياضية';
        final amenityName = english ? 'Swimming pool' : 'مسبح';
        final pages = <String>[];
        final client = MockClient((request) async {
          expect(request.headers['accept-language'], language);
          if (request.url.path.endsWith('/categories')) {
            return jsonResponse({
              'data': [
                {
                  'id': 7,
                  'slug': 'gym',
                  'name': categoryName,
                  'description': english ? 'Fitness and classes' : 'لياقة وحصص',
                },
              ],
            });
          }
          if (request.url.path.endsWith('/amenities')) {
            expect(request.url.queryParameters['per_page'], '100');
            return jsonResponse({
              'data': [
                {'id': 3, 'slug': 'pool', 'name': amenityName},
              ],
              'total': 1,
              'next_page_url': null,
            });
          }
          expect(request.url.queryParameters['category_id'], '7');
          expect(request.url.queryParameters['amenities[0]'], 'pool');
          pages.add(request.url.queryParameters['page']!);
          return jsonResponse({
            'data': [
              {
                ...place(1),
                'category': {'name': categoryName},
                'amenities': [
                  {'name': amenityName},
                ],
              },
            ],
            'current_page': int.parse(pages.last),
            'last_page': 2,
            'total': 2,
          });
        });
        final repo = ApiVenueRepository(
          client: client,
          baseUrl: 'https://example.test/api/v1',
          localizations: lookupAppLocalizations(Locale(language)),
        );
        expect((await repo.categories()).single.name, categoryName);
        expect((await repo.amenities()).single.name, amenityName);
        const query = VenueQuery(
          category: 'gym',
          filters: VenueFilters(amenities: {'pool'}),
        );
        final first = await repo.searchPage(query);
        expect(first.items.single.category, categoryName);
        expect(first.items.single.amenities, [amenityName]);
        await repo.searchPage(query, page: 2);
        expect(pages, ['1', '2']);
        client.close();
      }
    },
  );

  test('category descriptions come from the API', () async {
    final repo = repository(
      MockClient(
        (_) async => jsonResponse({
          'data': [
            {
              'id': 1,
              'name': 'أندية رياضية',
              'slug': 'gym',
              'description': 'لياقة، أجهزة وحصص جماعية',
            },
          ],
        }),
      ),
    );
    expect(
      (await repo.categories()).single.description,
      'لياقة، أجهزة وحصص جماعية',
    );
  });
  test(
    'loads only the requested page with no per-venue detail requests',
    () async {
      final requests = <Uri>[];
      final repo = repository(
        MockClient((request) async {
          requests.add(request.url);
          expect(request.url.path, '/api/v1/places');
          final page = int.parse(request.url.queryParameters['page']!);
          return jsonResponse({
            'data': [place(page)],
            'current_page': page,
            'last_page': 3,
            'total': 3,
          });
        }),
      );
      final first = await repo.searchPage(const VenueQuery());
      expect(requests, hasLength(1));
      expect(first.items.single.id, '1');
      expect(first.nextPage, 2);
      expect(first.total, 3);
      await repo.searchPage(const VenueQuery(), page: 2);
      expect(requests, hasLength(2));
      expect(requests.last.queryParameters['page'], '2');
    },
  );
  test(
    'passes search, category, GPS, radius, open-now and global sorting to backend',
    () async {
      final repo = repository(
        MockClient((request) async {
          if (request.url.path.endsWith('/categories')) {
            return jsonResponse({
              'data': [
                {'id': 7, 'name': 'أندية رياضية', 'slug': 'gym'},
              ],
              'last_page': 1,
            });
          }
          expect(request.url.queryParameters, containsPair('category_id', '7'));
          expect(request.url.queryParameters, containsPair('search', 'مكان'));
          expect(request.url.queryParameters, containsPair('sort', 'rating'));
          expect(request.url.queryParameters, containsPair('open_now', '1'));
          expect(request.url.queryParameters, containsPair('latitude', '24.8'));
          expect(
            request.url.queryParameters,
            containsPair('longitude', '46.6'),
          );
          expect(request.url.queryParameters, containsPair('radius_km', '5.0'));
          expect(request.url.queryParameters, containsPair('page', '2'));
          return jsonResponse({
            'data': [
              {
                ...place(1),
                'aggregate_rating': 4.5,
                'review_count': 12,
                'distance_km': 1.25,
              },
            ],
            'current_page': 2,
            'last_page': 2,
            'total': 11,
          });
        }),
      );
      final page = await repo.searchPage(
        const VenueQuery(
          text: ' مكان ',
          category: 'أندية رياضية',
          sort: VenueSort.rating,
          openNow: true,
          origin: GeoPoint(24.8, 46.6),
          nearby: true,
          radius: 5,
        ),
        page: 2,
      );
      final venue = page.items.single;
      expect(venue.rating, 4.5);
      expect(venue.reviewCount, 12);
      expect(venue.distance, 1.25);
      expect(venue.price, 299);
      expect(venue.openNow, isTrue);
      expect(venue.amenities, ['مسبح']);
      expect(venue.amenityDetails.single.icon, 'heroicon-o-sparkles');
      expect(venue.amenityDetails.single.slug, 'pool');
      expect(venue.image, 'http://127.0.0.1:8000/storage/demo/gym.png');
      expect(page.nextPage, isNull);
    },
  );
  test(
    'empty and unrated pages preserve server totals and null ratings',
    () async {
      final repo = repository(
        MockClient(
          (request) async => jsonResponse({
            'data': [place(1, price: null)..['images'] = []],
            'current_page': 1,
            'last_page': 1,
            'total': 1,
          }),
        ),
      );
      final venue = (await repo.search(const VenueQuery())).single;
      expect(venue.rating, isNull);
      expect(venue.reviewCount, 0);
      expect(venue.price, isNull);
      expect(venue.image, isEmpty);
    },
  );
  test(
    'failed page and category requests can be retried without fixture fallback',
    () async {
      var failed = true;
      final repo = repository(
        MockClient(
          (request) async => failed
              ? jsonResponse({}, 503)
              : request.url.path.endsWith('/categories')
              ? jsonResponse({
                  'data': [
                    {'id': 1, 'name': 'أندية رياضية', 'slug': 'gym'},
                  ],
                })
              : jsonResponse({
                  'data': [],
                  'current_page': 1,
                  'last_page': 1,
                  'total': 0,
                }),
        ),
      );
      await expectLater(
        repo.searchPage(const VenueQuery()),
        throwsA(isA<CatalogException>()),
      );
      await expectLater(repo.categories(), throwsA(isA<CatalogException>()));
      failed = false;
      expect(await repo.categories(), hasLength(1));
      expect((await repo.searchPage(const VenueQuery())).items, isEmpty);
    },
  );
  test(
    'local API exposes paginated card data and referenced photos',
    () async {
      final client = http.Client();
      addTearDown(client.close);
      final repo = repository(client);
      expect(await repo.categories(), isNotEmpty);
      final page = await repo.searchPage(const VenueQuery(), perPage: 2);
      expect(page.items, hasLength(2));
      expect(page.nextPage, 2);
      expect(page.total, greaterThan(2));
      final image = page.items
          .firstWhere((venue) => venue.image.isNotEmpty)
          .image;
      expect((await client.get(Uri.parse(image))).statusCode, 200);
    },
    skip: !const bool.fromEnvironment('LIVE_API_TEST'),
  );
}
