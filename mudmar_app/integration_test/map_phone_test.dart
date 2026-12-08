import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/core/network/api_config.dart';
import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/map_filters.dart';
import 'package:mudmar_app/features/discovery/presentation/map_screen.dart';

class ApiCall {
  ApiCall(this.method, this.uri, this.status, this.body);
  final String method;
  final Uri uri;
  final int status;
  final dynamic body;
}

class ObservedClient extends http.BaseClient {
  final inner = http.Client();
  final calls = <ApiCall>[];
  bool failPlaces = false;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (failPlaces && request.url.path.endsWith('/places')) {
      throw http.ClientException('Simulated connection failure');
    }
    final response = await inner.send(request);
    final bytes = await response.stream.toBytes();
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(bytes));
    } catch (_) {}
    calls.add(ApiCall(request.method, request.url, response.statusCode, body));
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }

  @override
  void close() {
    inner.close();
    super.close();
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'phone map actions and filters use the real API',
    (tester) async {
      final client = ObservedClient();
      final checks = <String>[];
      void passed(String name) {
        checks.add(name);
        debugPrint('PHONE_CHECK PASS $name');
      }

      final cache = await LocationCache.open();
      final repository = ApiVenueRepository(
        client: client,
        baseUrl: ApiConfig.baseUrl,
      );
      final container = ProviderContainer(
        overrides: [
          venueRepositoryProvider.overrideWithValue(repository),
          locationCacheProvider.overrideWithValue(cache),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        container.dispose();
        client.close();
      });
      Future<void> until(
        bool Function() ready,
        String label, {
        int seconds = 40,
      }) async {
        final deadline = DateTime.now().add(Duration(seconds: seconds));
        while (!ready()) {
          if (DateTime.now().isAfter(deadline)) fail('Timed out: $label');
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tester.pump(const Duration(milliseconds: 300));
      }

      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pump(const Duration(milliseconds: 350));
      }

      Future<void> mapReady() async {
        await until(
          () =>
              container.read(mapCenterProvider) != null &&
              !container.read(mapFeedProvider).isLoading &&
              container.read(mapFeedProvider).hasValue,
          'map API response',
        );
        expect(
          container.read(mapFeedProvider).requireValue.loadMoreError,
          isNull,
        );
        expect(tester.takeException(), isNull);
      }

      Future<void> openFilters() async {
        await tap(find.byTooltip('تصفية'));
        await until(
          () => find.text('عرض النتائج').evaluate().isNotEmpty,
          'filter sheet',
        );
        await until(
          () => find.byType(AmenityShimmer).evaluate().isEmpty,
          'amenities API',
        );
      }

      Future<void> option(String label) async {
        final target = find.text(label);
        final scroll = find
            .descendant(
              of: find.byType(MapFiltersEditor).last,
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          target,
          200,
          scrollable: scroll,
          maxScrolls: 40,
        );
        await tester.pump(const Duration(milliseconds: 250));
        await tap(target.last);
      }

      List<ApiCall> placeCalls(int start) => client.calls
          .skip(start)
          .where((c) => c.method == 'GET' && c.uri.path.endsWith('/places'))
          .toList();
      void verifyRows(Map<String, String> expected, int start) {
        final requests = placeCalls(start);
        expect(requests, isNotEmpty);
        final ids = <String>[];
        for (final call in requests) {
          expect(call.status, 200);
          final params = call.uri.queryParameters;
          expect(params['radius_km'], '7.0');
          expect(int.parse(params['per_page']!), lessThanOrEqualTo(50));
          for (final entry in expected.entries) {
            expect(params[entry.key], entry.value, reason: entry.key);
          }
          for (final dynamic row in call.body['data']) {
            ids.add('${row['id']}');
            expect(
              (row['distance_km'] as num).toDouble(),
              lessThanOrEqualTo(7.00001),
            );
            if (expected.containsKey('section')) {
              expect(row['section'], expected['section']);
            }
            if (expected.containsKey('min_rating')) {
              expect(
                (row['aggregate_rating'] as num).toDouble(),
                greaterThanOrEqualTo(double.parse(expected['min_rating']!)),
              );
            }
            if (expected.containsKey('amenities[0]')) {
              expect(
                (row['amenities'] as List).map((dynamic a) => a['slug']),
                contains(expected['amenities[0]']),
              );
            }
            for (final dynamic package in row['packages']) {
              if (expected.containsKey('min_price')) {
                expect(
                  package['price_riyal'],
                  greaterThanOrEqualTo(int.parse(expected['min_price']!)),
                );
              }
              if (expected.containsKey('max_price')) {
                expect(
                  package['price_riyal'],
                  lessThanOrEqualTo(int.parse(expected['max_price']!)),
                );
              }
              if (expected.containsKey('duration_days')) {
                expect(
                  package['validity_days'],
                  int.parse(expected['duration_days']!),
                );
              }
            }
            if (expected['open_now'] == '1') {
              final now = DateTime.now().toUtc().add(const Duration(hours: 3));
              final current = now.hour * 3600 + now.minute * 60 + now.second;
              int time(String value) {
                final parts = value.split(':').map(int.parse).toList();
                return parts[0] * 3600 + parts[1] * 60 + parts[2];
              }

              expect(
                (row['opening_hours'] as List).any(
                  (dynamic h) =>
                      h['weekday'] == now.weekday % 7 &&
                      time(h['opens_at']) <= current &&
                      time(h['closes_at']) > current,
                ),
                isTrue,
              );
            }
            if (expected['open_24_hours'] == '1') {
              for (var day = 0; day < 7; day++) {
                expect(
                  (row['opening_hours'] as List).any(
                    (dynamic h) =>
                        h['weekday'] == day &&
                        h['opens_at'] == '00:00:00' &&
                        (h['closes_at'] as String).compareTo('23:59:00') >= 0,
                  ),
                  isTrue,
                );
              }
            }
          }
        }
        expect(
          container
              .read(mapFeedProvider)
              .requireValue
              .items
              .map((v) => v.id)
              .toList(),
          ids,
        );
      }

      Future<void> apply(String name, Map<String, String> expected) async {
        final start = client.calls.length;
        await tap(find.text('عرض النتائج').last);
        await until(() => placeCalls(start).isNotEmpty, '$name request');
        await mapReady();
        verifyRows(expected, start);
        passed(name);
      }

      Future<void> reset() async {
        await openFilters();
        await tap(find.text('مسح الكل'));
      }

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MudmarApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await until(
        () => find.text('الخريطة').evaluate().isNotEmpty,
        'home navigation ready',
      );
      // Enter through the phone's real bottom-navigation action.
      final initialStart = client.calls.length;
      await tap(find.text('الخريطة').last);
      await mapReady();
      verifyRows({}, initialStart);
      expect(find.byType(MapVenuePreview), findsNothing);
      passed('navigation, current GPS, fixed 7 km API load, no automatic card');
      final gps = container.read(mapCenterProvider)!;
      await until(
        () =>
            tester.widget<GoogleMap>(find.byType(GoogleMap)).markers.isNotEmpty,
        'picture markers',
        seconds: 30,
      );
      expect(
        tester
            .widget<GoogleMap>(find.byType(GoogleMap))
            .markers
            .every((m) => m.icon != BitmapDescriptor.defaultMarker),
        isTrue,
      );
      passed('picture markers ready without red fallbacks');

      // Native platform-view gestures are also checked manually with ADB after this suite.
      // Exercise the actual marker callback, then tap the rendered card and verify detail/visit APIs.
      final marker = tester
          .widget<GoogleMap>(find.byType(GoogleMap))
          .markers
          .first;
      marker.onTap!();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MapVenuePreview), findsOneWidget);
      final detailStart = client.calls.length;
      await tap(find.byType(MapVenuePreview));
      await until(
        () => client.calls
            .skip(detailStart)
            .any((c) => c.uri.path.endsWith('/visits')),
        'place detail and visit APIs',
      );
      expect(
        client.calls
            .skip(detailStart)
            .any(
              (c) =>
                  c.method == 'GET' &&
                  c.uri.path.endsWith('/places/${marker.markerId.value}') &&
                  c.status == 200,
            ),
        isTrue,
      );
      expect(
        client.calls
            .skip(detailStart)
            .any(
              (c) =>
                  c.method == 'POST' &&
                  c.uri.path.endsWith('/visits') &&
                  c.status == 200,
            ),
        isTrue,
      );
      await tap(find.byTooltip('رجوع').first);
      await mapReady();
      passed('marker callback, bottom card, details GET and visit POST, back');
      tester.widget<GoogleMap>(find.byType(GoogleMap)).onTap!(
        const LatLng(24, 46),
      );
      await tester.pump();
      expect(find.byType(MapVenuePreview), findsNothing);
      passed('map tap dismisses place card');

      // Google Places uses the native SDK, not fixture suggestions.
      await tester.enterText(
        find.byType(TextField).first,
        'Kingdom Centre Riyadh',
      );
      await until(
        () => find.byType(ListTile).evaluate().isNotEmpty,
        'real Google autocomplete',
        seconds: 25,
      );
      await tap(find.byType(ListTile).first);
      await until(
        () =>
            (container.read(mapCenterProvider)!.latitude - gps.latitude).abs() >
            .05,
        'Google result coordinates',
      );
      await mapReady();
      expect(
        container.read(mapCenterProvider)!.latitude,
        inInclusiveRange(16, 33),
      );
      expect(
        container.read(mapCenterProvider)!.longitude,
        inInclusiveRange(34, 56),
      );
      expect(container.read(queryProvider).text, '');
      passed('live Saudi Google autocomplete and destination API reload');
      await tap(find.byTooltip('مسح البحث'));
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '',
      );
      passed('clear Google search');
      final recenterStart = client.calls.length;
      await tap(find.byTooltip('موقعي الحالي'));
      await until(
        () =>
            (container.read(mapCenterProvider)!.latitude - gps.latitude).abs() <
            .01,
        'GPS recenter',
      );
      await until(() => placeCalls(recenterStart).isNotEmpty, 'recenter API');
      await mapReady();
      passed('current-location button and refreshed API');

      // Closing or dismissing draft edits must not request a different catalog.
      await openFilters();
      final amenities = await repository.amenities();
      expect(amenities, hasLength(20));
      passed('all 20 backend amenities load without pagination');
      await option(amenities.first.name);
      final draftStart = client.calls.length;
      await tap(find.byTooltip('إغلاق التصفية'));
      expect(container.read(queryProvider).filters.amenities, isEmpty);
      expect(placeCalls(draftStart), isEmpty);
      passed('close discards draft without applying API filters');

      for (final amenity in amenities) {
        await reset();
        await option(amenity.name);
        await apply('amenity ${amenity.slug}', {'amenities[0]': amenity.slug});
      }
      for (final entry in {
        'men': 'للرجال فقط',
        'women': 'للنساء فقط',
        'both': 'للرجال والنساء',
      }.entries) {
        await reset();
        await option(entry.value);
        await apply('section ${entry.key}', {'section': entry.key});
      }
      for (final rating in [3.0, 4.0, 4.5, 5.0]) {
        await reset();
        await option('${arabicNumber(rating)}+ ☆');
        await apply('rating $rating', {'min_rating': '$rating'});
      }
      for (final entry in {
        1: 'يوم',
        7: 'أسبوع',
        30: 'شهر',
        90: '٣ أشهر',
        365: 'سنة',
      }.entries) {
        await reset();
        await option(entry.value);
        await apply('duration ${entry.key}', {'duration_days': '${entry.key}'});
      }
      for (final entry in {
        'open_now': 'مفتوح الآن',
        'open_24_hours': 'مفتوح ٢٤ ساعة',
      }.entries) {
        await reset();
        await option(entry.value);
        await apply(entry.key, {entry.key: '1'});
      }
      await reset();
      await option('من · ٠ ر.س');
      await until(
        () => find.byType(TextFormField).evaluate().length == 2,
        'price inputs',
      );
      await tester.enterText(find.byType(TextFormField).at(0), '500');
      await tester.enterText(find.byType(TextFormField).at(1), '100');
      await tap(find.text('تأكيد'));
      expect(find.text('أدخل حدًا أعلى صحيحًا'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), '١٠٠');
      await tester.enterText(find.byType(TextFormField).at(1), '٥٠٠');
      await tap(find.text('تأكيد'));
      await apply(
        'Arabic price inputs, validation, same-package price filtering',
        {'min_price': '100', 'max_price': '500'},
      );

      await reset();
      await option('نطاق السعر');
      final slider = find.byType(RangeSlider);
      final rect = tester.getRect(slider);
      await tester.dragFrom(
        Offset(rect.right - 20, rect.center.dy),
        const Offset(-35, 0),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await apply('price slider', {});
      expect(container.read(queryProvider).filters.minPrice, greaterThan(0));

      await reset();
      await option('مسبح');
      await option('للرجال والنساء');
      await option('٤+ ☆');
      await option('شهر');
      await apply('combined amenity, section, rating and duration filters', {
        'amenities[0]': 'pool',
        'section': 'both',
        'min_rating': '4.0',
        'duration_days': '30',
      });
      await reset();
      await tap(find.byTooltip('عرض التصفية بصفحة كاملة'));
      await until(
        () => find.text('خصّص بحثك').evaluate().isNotEmpty,
        'full-page filters',
      );
      await option('للنساء فقط');
      await apply('full-page filter applies section', {'section': 'women'});
      await reset();
      await apply('clear all restores unfiltered 7 km results', {});
      expect(container.read(queryProvider).filters.section, isNull);
      expect(container.read(queryProvider).filters.amenities, isEmpty);
      expect(container.read(queryProvider).filters.minRating, isNull);
      expect(container.read(queryProvider).filters.durationDays, isNull);
      expect(container.read(queryProvider).openNow, isFalse);

      // Failure/retry uses a simulated transport outage; all successful responses stay real.
      client.failPlaces = true;
      container.invalidate(mapFeedProvider);
      await until(
        () => container.read(mapFeedProvider).hasError,
        'simulated connection failure',
      );
      expect(find.text('تعذّر تحميل الأماكن'), findsOneWidget);
      expect(find.text('تعديل التصفية'), findsNothing);
      client.failPlaces = false;
      await tap(find.text('إعادة المحاولة'));
      await mapReady();
      passed('simulated transport failure and real API retry recovery');
      expect(tester.takeException(), isNull);
      binding.reportData = {
        'checks': checks,
        'requests': client.calls.length,
        'apiBase': ApiConfig.baseUrl,
      };
      debugPrint('PHONE_AUDIT ${jsonEncode(binding.reportData)}');
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
