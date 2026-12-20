import 'package:mudmar_app/features/memberships/slot_checkout_screen.dart';
import 'package:mudmar_app/l10n/localization.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/features/compare/compare_controller.dart';
import 'package:mudmar_app/features/compare/compare_screen.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/core/location/place_search_service.dart';
import 'package:mudmar_app/features/ai/ai_location_sheet.dart';
import 'package:mudmar_app/features/ai/ai_assistant.dart';
import 'package:mudmar_app/features/ai/ai_screen.dart';
import 'package:mudmar_app/features/ai/ai_feedback.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import '../../support/demo_venue_repository.dart';

class SignedIn extends AuthController {
  @override
  Future<AuthSession?> build() async =>
      const AuthSession('token', 'Test', 'test@test.com');
}

class FakeAssistant extends AiAssistant {
  FakeAssistant(super.ref);
  bool fail = false;
  AiReply? response;
  Completer<void>? pending;
  final sent = <Map<String, dynamic>>[];
  final contexts = <AiRequestContext>[];
  final texts = <String>[];
  @override
  Future<AiReply> send(
    String message,
    Map<String, dynamic> preferences, {
    AiRequestContext context = const AiRequestContext(),
  }) async {
    contexts.add(context);
    texts.add(message);
    sent.add(Map.of(preferences));
    await pending?.future;
    if (fail) {
      fail = false;
      throw Exception('offline');
    }
    return response ??
        AiReply('أبحث لك الآن', true, {
          'search': '',
          'max_price': 300,
          'duration_days': 30,
          'amenities': ['pool'],
          'sort': 'price',
          'use_location': false,
        });
  }
}

class PagedCatalog extends DemoVenueRepository {
  final calls = <({int page, VenueQuery query})>[];
  bool empty = false;
  Completer<void>? pending;
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) async {
    calls.add((page: page, query: query));
    await pending?.future;
    return VenuePage(
      items: empty
          ? []
          : DemoVenueRepository.venues.skip((page - 1) * 5).take(5).toList(),
      total: empty ? 0 : 10,
      nextPage: !empty && page == 1 ? 2 : null,
    );
  }
}

class HttpBudgetCatalog extends PagedCatalog {
  HttpBudgetCatalog(this.repository);
  final ApiVenueRepository repository;
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) {
    calls.add((page: page, query: query));
    return repository.searchPage(query, page: page, perPage: perPage);
  }
}

class AiTestLocation extends LocationController {
  AiTestLocation({this.available = true});
  final bool available;
  int calls = 0;
  @override
  LocationState build() => available
      ? const LocationState(
          point: GeoPoint(24.75, 46.65),
          address: AreaAddress(city: 'الرياض'),
        )
      : const LocationState();
  @override
  Future<void> locate({bool preserveSelection = false}) async {
    calls++;
    state = available
        ? const LocationState(point: GeoPoint(24.75, 46.65))
        : const LocationState(failure: LocationFailure(LocationProblem.denied));
  }
}

class AiPlaces implements PlaceSearchService {
  final searches = <String>[];
  final pending = <String, Completer<List<PlaceSuggestion>>>{};
  bool failSearch = false, failResolve = false;
  int ended = 0;
  static const destination = ResolvedLocation(
    GeoPoint(24.82, 46.63),
    AreaAddress(city: 'الرياض', neighborhood: 'النرجس', placeName: 'حي النرجس'),
  );
  @override
  Future<List<PlaceSuggestion>> search(String query) async {
    searches.add(query);
    if (failSearch) throw Exception('offline');
    return pending[query]?.future ??
        [
          PlaceSuggestion(
            id: query,
            title: query,
            subtitle: 'الرياض، السعودية',
          ),
        ];
  }

  @override
  Future<ResolvedLocation> resolve(PlaceSuggestion suggestion) async {
    if (failResolve) throw Exception('resolve failed');
    return destination;
  }

  @override
  Future<void> endSession() async {
    ended++;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('ThmanyahSans')
          ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
          ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf')))
        .load();
  });
  Future<({FakeAssistant ai, PagedCatalog catalog})> mount(
    WidgetTester tester, {
    bool navigation = false,
    PlaceSearchService? places,
    AiTestLocation? location,
    PagedCatalog? catalogOverride,
    http.Client? client,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    late FakeAssistant ai;
    final catalog = catalogOverride ?? PagedCatalog();
    bool routerInitialized = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(SignedIn.new),
          authClientProvider.overrideWithValue(
            client ?? MockClient((request) async => http.Response('{}', 200)),
          ),
          aiAssistantProvider.overrideWith((ref) => ai = FakeAssistant(ref)),
          venueRepositoryProvider.overrideWithValue(catalog),
          locationProvider.overrideWith(() => location ?? AiTestLocation()),
          if (places != null)
            placeSearchServiceProvider.overrideWithValue(places),
          for (final venue in DemoVenueRepository.venues)
            comparisonDetailsProvider(
              venue.id,
            ).overrideWith((_) async => (place: venue, branches: 1)),
        ],
        child: navigation
            ? Consumer(
                builder: (context, ref, child) {
                  final router = ref.watch(routerProvider);
                  if (!routerInitialized) {
                    routerInitialized = true;
                    router.go('/ai');
                  }
                  return MaterialApp.router(
                    theme: AppTheme.light,
                    locale: const Locale('ar'),
                    supportedLocales: const [Locale('ar')],
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    routerConfig: router,
                  );
                },
              )
            : MaterialApp(
                theme: AppTheme.light,
                locale: const Locale('ar'),
                supportedLocales: const [Locale('ar')],
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: const RepaintBoundary(
                  key: ValueKey('screen'),
                  child: AiScreen(),
                ),
              ),
      ),
    );
    await tester.pumpAndSettle();
    // Instantiate without issuing a request.
    final context = tester.element(find.byType(AiScreen));
    ProviderScope.containerOf(context).read(aiAssistantProvider);
    return (ai: ai, catalog: catalog);
  }

  Future<void> openLocation(WidgetTester tester) async {
    final action = find.text(
      lookupAppLocalizations(const Locale('ar')).changeLocation2,
    );
    await tester.scrollUntilVisible(
      action,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
  }

  Future<void> openOption(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('المحادثات والإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, label));
    await tester.pumpAndSettle();
  }

  testWidgets('assistant sheets explain empty lists and close in RTL', (
    tester,
  ) async {
    final client = MockClient(
      (request) async =>
          http.Response('{"data":[],"total":0,"last_page":1}', 200),
    );
    addTearDown(client.close);
    await mount(tester, client: client);
    for (final entry in {
      'المحادثات': 'ستظهر محادثاتك',
      'حجوزاتي': 'ليس لديك حجوزات',
      'اشتراكاتي': 'ليس لديك اشتراكات',
      'احجز مجددًا': 'لا توجد حجوزات سابقة',
      'تنبيهاتي': 'لا توجد تنبيهات',
    }.entries) {
      await openOption(tester, entry.key);
      expect(find.textContaining(entry.value), findsOneWidget);
      await tester.tap(find.byTooltip('إغلاق').last);
      await tester.pumpAndSettle();
      expect(find.textContaining(entry.value), findsNothing);
    }
  });

  testWidgets(
    'memory erase requires confirmation and preserves the draft on back',
    (tester) async {
      final writes = <Object?>[];
      final client = MockClient((request) async {
        if (request.method == 'PUT') {
          writes.add(jsonDecode(utf8.decode(request.bodyBytes))['preferences']);
        }
        return http.Response('{"preferences":"padel"}', 200);
      });
      addTearDown(client.close);
      await mount(tester, client: client);
      await openOption(tester, 'ذاكرة المساعد');
      await tester.enterText(find.byType(TextFormField), 'indoor');
      await tester.tap(find.text('مسح الذاكرة'));
      await tester.pumpAndSettle();
      expect(find.text('مسح الذاكرة؟'), findsOneWidget);
      await tester.tap(find.text('رجوع'));
      await tester.pumpAndSettle();
      expect(find.text('indoor'), findsOneWidget);
      expect(writes, isEmpty);
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(writes, ['indoor']);
    },
  );

  testWidgets('booking reminder submits only after reviewing the interval', (
    tester,
  ) async {
    final writes = <Object?>[];
    final client = MockClient((request) async {
      if (request.method == 'POST') writes.add(jsonDecode(request.body));
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 42,
              'type': 'slot',
              'status': 'confirmed',
              'place': {'name': 'Padel Club'},
              'slot_booking': {
                'starts_at': '2099-12-20T14:00:00Z',
                'ends_at': '2099-12-20T15:00:00Z',
              },
            },
          ],
          'total': 1,
          'last_page': 1,
        }),
        200,
      );
    });
    addTearDown(client.close);
    await mount(tester, client: client);
    await openOption(tester, 'حجوزاتي');
    await tester.tap(find.text('ذكّرني'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ساعتين'));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    await tester.tap(find.text('ضبط التذكير'));
    await tester.pumpAndSettle();
    expect(writes, [
      {'booking_id': 42, 'minutes': 120},
    ]);
  });

  testWidgets(
    'saved conversation can resume without stale cards or another prompt',
    (tester) async {
      Map<String, dynamic>? stored;
      String? thread;
      final client = MockClient((request) async {
        final path = request.url.path;
        Object result = {};
        if (path.endsWith('/ai/chats')) {
          result = {
            'total': 1,
            'last_page': 1,
            'data': [
              {
                'thread': thread,
                'title': 'محفوظ',
                'updated_at': '2026-12-18T16:00:00Z',
              },
            ],
          };
        } else if (path.contains('/ai/chats/')) {
          if (request.method == 'PUT') {
            stored = jsonDecode(utf8.decode(request.bodyBytes));
            thread = request.url.pathSegments.last;
          } else {
            result = stored!;
          }
        }
        return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
      });
      addTearDown(client.close);
      final state = await mount(tester, client: client);
      await tester.enterText(find.byType(TextField), 'نادي خاص');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(stored!['history'], hasLength(2));
      await tester.tap(find.byTooltip('محادثة جديدة'));
      await tester.pumpAndSettle();
      expect(find.text('نادي خاص'), findsNothing);
      await tester.tap(find.byTooltip('المحادثات والإعدادات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المحادثات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('محفوظ'));
      await tester.pumpAndSettle();
      expect(find.text('نادي خاص'), findsOneWidget);
      expect(find.text('تحديث النتائج'), findsOneWidget);
      expect(state.ai.sent, hasLength(1));
      expect(state.catalog.calls, hasLength(1));
    },
  );

  test('streamed previews stay separate from the validated action', () async {
    final previews = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Accept'], 'application/x-ndjson');
      expect(request.headers['Authorization'], 'Bearer token');
      final events = [
        {'preview': 'أبحث'},
        {'preview': 'أبحث الآن'},
        {
          'result': {
            'action': 'reminder',
            'reply': 'اختر الحجز',
            'preferences': {'sort': 'best'},
            'reminder_minutes': 30,
          },
        },
      ];
      return http.Response.bytes(
        utf8.encode(events.map(jsonEncode).join('\n')),
        200,
      );
    });
    addTearDown(client.close);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(SignedIn.new),
        authClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(container.dispose);
    final result = await container
        .read(aiAssistantProvider)
        .send('ذكّرني', {}, context: AiRequestContext(onPreview: previews.add));
    expect(previews, ['أبحث', 'أبحث الآن']);
    expect(result.nextAction, AiAction.reminder);
    expect(result.reminderMinutes, 30);
  });

  testWidgets(
    'court chip opens review for the exact quoted resource without placing a booking',
    (tester) async {
      final day = riyadhToday();
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add(request.url.path);
        if (!request.url.path.endsWith('/ai/search')) {
          return http.Response('{}', 200);
        }
        expect(request.bodyFields['slot_budget'], '150');
        expect(request.bodyFields.containsKey('max_price'), isFalse);
        expect(request.bodyFields['duration_minutes'], '90');
        expect(request.bodyFields['slot_time'], '21:00');
        return http.Response(
          jsonEncode({
            'current_page': 1,
            'last_page': 1,
            'total': 1,
            'data': [
              {
                'name': 'My Court',
                'id': 72,
                'booking_type': 'both',
                'slot_preview': [
                  {
                    'resource_id': 42,
                    'resource_name': 'Indoor 1',
                    'price_riyal': 120,
                    'starts_at': '${day}T18:00:00Z',
                    'ends_at': '${day}T19:30:00Z',
                  },
                ],
              },
            ],
          }),
          200,
        );
      });
      addTearDown(client.close);
      final catalog = HttpBudgetCatalog(
        ApiVenueRepository(
          client: client,
          baseUrl: 'https://example.test/api/v1',
        ),
      );
      final state = await mount(
        tester,
        navigation: true,
        client: client,
        catalogOverride: catalog,
      );
      state.ai.response = AiReply('أبحث لك', true, {
        'booking_type': 'slots',
        'slot_budget': 150,
        'duration_minutes': 90,
        'date': day,
        'time': '21:00',
        'sort': 'best',
      });
      await tester.enterText(find.byType(TextField), 'ملعب اليوم');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      final chip = find.byWidgetPredicate(
        (widget) =>
            widget is ActionChip &&
            widget.label is Text &&
            ((widget.label as Text).data ?? '').startsWith('٢١:٠٠'),
      );
      await tester.scrollUntilVisible(
        chip,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      final review = tester
          .widget<SlotCheckoutScreen>(find.byType(SlotCheckoutScreen))
          .selection;
      expect(review.resource.id, '42');
      expect(review.slot.price, 120);
      expect(review.slot.end.difference(review.slot.start).inMinutes, 90);
      expect(requests.any((p) => p.endsWith('/bookings')), isFalse);
    },
  );

  testWidgets('starter fits RTL and keeps composer visible with keyboard', (
    tester,
  ) async {
    final state = await mount(tester);
    expect(state.catalog.calls, isEmpty);
    expect(find.text('خلّنا نلقى مكانك المناسب'), findsOneWidget);
    if (Platform.environment['AI_SCREENSHOT'] case final path?) {
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('screen')),
        );
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(find.byTooltip('إرسال الرسالة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gym starter follows the selected neighborhood', (tester) async {
    await mount(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AiScreen)),
    );
    container
        .read(locationProvider.notifier)
        .selectLocation(
          const ResolvedLocation(
            GeoPoint(24.8, 46.6),
            AreaAddress(city: 'الرياض', neighborhood: 'النرجس'),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('نادي بالنرجس بحدود ٣٠٠ ريال'), findsOneWidget);
    expect(find.text('نادي قريب مني بحدود ٣٠٠ ريال'), findsNothing);
    container
        .read(locationProvider.notifier)
        .selectLocation(
          const ResolvedLocation(
            GeoPoint(24.7, 46.6),
            AreaAddress(city: 'الرياض', neighborhood: 'الملقا'),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('نادي بالملقا بحدود ٣٠٠ ريال'), findsOneWidget);
    expect(find.text('نادي بالنرجس بحدود ٣٠٠ ريال'), findsNothing);
  });

  testWidgets(
    'search pages on user scroll and preserves filters on refinement',
    (tester) async {
      final state = await mount(tester);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      expect(state.catalog.calls.map((c) => c.page), [1]);
      final carousel = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      await tester.ensureVisible(carousel);
      for (var i = 0; i < 9 && state.catalog.calls.length == 1; i++) {
        await tester.drag(carousel, const Offset(600, 0));
        await tester.pumpAndSettle();
      }
      expect(state.catalog.calls.map((c) => c.page), [1, 2]);
      expect(state.catalog.calls.last.query.text, '');
      expect(state.catalog.calls.last.query.filters.amenities, {'pool'});
      await tester.enterText(find.byType(TextField), 'أرخص');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.ai.sent, hasLength(1));
      expect(state.catalog.calls.last.query.filters.maxPrice, 300);
      expect(state.catalog.calls.last.query.filters.durationDays, 30);
      expect(state.catalog.calls.last.page, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed request retries without duplicating user message', (
    tester,
  ) async {
    final state = await mount(tester);
    state.ai.fail = true;
    await tester.enterText(find.byType(TextField), 'أبغى نادي');
    await tester.tap(find.byTooltip('إرسال الرسالة'));
    await tester.pumpAndSettle();
    expect(find.text('أبغى نادي'), findsOneWidget);
    await tester.ensureVisible(find.text('إعادة المحاولة'));
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('أبغى نادي'), findsOneWidget);
    expect(state.ai.sent.length, 2);
    expect(state.catalog.calls.length, 1);
  });
  testWidgets(
    'refinement keeps previous results while loading and on failure',
    (tester) async {
      final state = await mount(tester);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      state.ai.pending = Completer<void>();
      state.ai.fail = true;
      await tester.enterText(
        find.byType(TextField),
        'أماكن تناسب تمارين السباحة',
      );
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pump(const Duration(milliseconds: 300));
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.scrollUntilVisible(
        find.text(DemoVenueRepository.venues.first.name),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(DemoVenueRepository.venues.first.name, skipOffstage: false),
        findsOneWidget,
      );
      expect(state.catalog.calls.length, 1);
      state.ai.pending!.complete();
      await tester.pumpAndSettle();
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.scrollUntilVisible(
        find.text(DemoVenueRepository.venues.first.name),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(DemoVenueRepository.venues.first.name, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.textContaining('Exception:'), findsNothing);
    },
  );

  testWidgets('removing amenity queries only first page and preserves budget', (
    tester,
  ) async {
    final state = await mount(tester);
    await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
    await tester.pumpAndSettle();
    final chip = tester
        .widgetList<InputChip>(find.byType(InputChip))
        .firstWhere((chip) => (chip.label as Text).data == 'مسبح');
    chip.onDeleted!();
    await tester.pumpAndSettle();
    expect(state.catalog.calls.length, 2);
    expect(state.catalog.calls.last.page, 1);
    expect(state.catalog.calls.last.query.filters.amenities, isEmpty);
    expect(state.catalog.calls.last.query.filters.maxPrice, 300);
    await tester.enterText(find.byType(TextField), 'الأقرب');
    await tester.tap(find.byTooltip('إرسال الرسالة'));
    await tester.pumpAndSettle();
    expect(state.ai.sent.last['amenities'], isEmpty);
    expect(state.ai.sent.last.containsKey('date'), isTrue);
  });

  testWidgets(
    'opening AI starts fresh and ignores previously saved conversation',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'ai_conversation_v1_test%40test.com': jsonEncode({
          'messages': [
            {'user': true, 'text': 'محادثتي المحفوظة'},
            {'user': false, 'text': 'رد محفوظ'},
          ],
          'preferences': {'search': 'الياسمين', 'max_price': 300},
        }),
      });
      final state = await mount(tester);
      expect(find.text('محادثتي المحفوظة'), findsNothing);
      expect(find.text('رد محفوظ'), findsNothing);
      expect(find.text('خلّنا نلقى مكانك المناسب'), findsOneWidget);
      expect(state.ai.sent, isEmpty);
      expect(state.catalog.calls, isEmpty);
    },
  );

  testWidgets('no match alternatives change only the chosen requirement', (
    tester,
  ) async {
    final state = await mount(tester);
    state.catalog.empty = true;
    await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
    await tester.pumpAndSettle();
    expect(find.text('وش النشاط اللي تفضّله؟'), findsNothing);
    expect(find.text('وين تفضّل تتمرّن؟'), findsNothing);
    await tester.ensureVisible(find.text('زيادة الميزانية ٢٠٪'));
    await tester.tap(find.text('زيادة الميزانية ٢٠٪'));
    await tester.pumpAndSettle();
    expect(state.catalog.calls.last.query.filters.maxPrice, 360);
    expect(state.catalog.calls.last.query.filters.amenities, {'pool'});
    expect(state.ai.sent.length, 1);
  });
  testWidgets(
    'comparison lets user choose two venues and limits further selection',
    (tester) async {
      await mount(tester);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      final carousel = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      await tester.ensureVisible(carousel);
      for (final index in [0, 2, 3]) {
        final name = find.text(DemoVenueRepository.venues[index].name);
        await tester.scrollUntilVisible(
          name,
          180,
          scrollable: find.descendant(
            of: carousel,
            matching: find.byType(Scrollable),
          ),
        );
        final card = find.ancestor(of: name, matching: find.byType(Card));
        final checkbox = tester.widget<CheckboxListTile>(
          find.descendant(of: card, matching: find.byType(CheckboxListTile)),
        );
        if (index == 3) {
          expect(checkbox.onChanged, isNull);
        } else {
          expect(checkbox.value, isFalse);
          checkbox.onChanged!(true);
          await tester.pumpAndSettle();
        }
      }
    },
  );
  testWidgets('recommendations show a partial next card without prefetching', (
    tester,
  ) async {
    final state = await mount(tester);
    await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
    await tester.pumpAndSettle();
    final carousel = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    await tester.ensureVisible(carousel);
    await tester.pumpAndSettle();
    final viewport = tester.getRect(carousel);
    final first = tester.getRect(
      find.byKey(const ValueKey('ai-venue-venue-0')),
    );
    final second = tester.getRect(
      find.byKey(const ValueKey('ai-venue-venue-1')),
    );
    expect(first.width, lessThan(viewport.width));
    expect(first.height, lessThan(370));
    expect(second.right, greaterThan(viewport.left));
    expect(second.right, lessThan(viewport.right));
    expect(second.left, lessThan(viewport.left));
    expect(state.catalog.calls.map((c) => c.page), [1]);
    expect(tester.takeException(), isNull);
  });
  testWidgets('AI choices survive route navigation into comparison results', (
    tester,
  ) async {
    await mount(tester, navigation: true);
    await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
    await tester.pumpAndSettle();
    for (final index in [0, 2]) {
      final name = find.text(DemoVenueRepository.venues[index].name);
      final card = find.ancestor(of: name, matching: find.byType(Card));
      final checkbox = tester.widget<CheckboxListTile>(
        find.descendant(of: card, matching: find.byType(CheckboxListTile)),
      );
      checkbox.onChanged!(true);
      await tester.pumpAndSettle();
    }
    final compare = find.text('قارن اختياراتي (2/2)');
    await tester.scrollUntilVisible(
      compare,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(compare);
    await tester.pumpAndSettle();
    expect(find.byType(CompareScreen), findsOneWidget);
    expect(find.byType(ComparisonResults), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CompareScreen)),
    );
    expect(container.read(comparisonProvider).map((v) => v.id), [
      'venue-0',
      'venue-2',
    ]);
    expect(find.text('قارن قبل ما تختار'), findsNothing);
    container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(find.byType(AiScreen), findsOneWidget);
    expect(find.text('خلّنا نلقى مكانك المناسب'), findsNothing);
    expect(find.byKey(const ValueKey('ai-inline-comparison')), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('ai-conversation')),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsWidgets);
    expect(find.byKey(const ValueKey('ai-venue-venue-0')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('loading bubble follows request then catalog stage', (
    tester,
  ) async {
    final state = await mount(tester);
    state.ai.pending = Completer<void>();
    state.catalog.pending = Completer<void>();
    await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
    await tester.pump();
    expect(find.text('دقايق، خلّيني أفكّر…'), findsOneWidget);
    if (Platform.environment['AI_LOADING_SCREENSHOT'] case final path?) {
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('screen')),
        );
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    expect(find.byKey(const ValueKey('ai-result-skeleton')), findsNothing);
    expect(state.catalog.calls, isEmpty);
    state.ai.pending!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('قاعد أشوف لك الخيارات…'), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-result-skeleton')), findsNothing);
    state.catalog.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AiSearchFeedback), findsNothing);
    expect(find.byKey(const ValueKey('ai-result-skeleton')), findsNothing);
    expect(state.catalog.calls.map((c) => c.page), [1]);
  });

  testWidgets(
    'cancelling a slow search discards its late reply and permits retry',
    (tester) async {
      final state = await mount(tester);
      state.ai.pending = Completer<void>();
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 12));
      await tester.ensureVisible(find.text('إلغاء البحث'));
      await tester.tap(find.text('إلغاء البحث'));
      await tester.pumpAndSettle();
      state.ai.pending!.complete();
      await tester.pumpAndSettle();
      expect(state.catalog.calls, isEmpty);
      expect(find.byType(AiSearchFeedback), findsNothing);
      expect(find.text('أبحث لك الآن'), findsNothing);
      await tester.ensureVisible(find.text('إعادة المحاولة'));
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(state.catalog.calls.map((c) => c.page), [1]);
      expect(state.ai.sent, hasLength(2));
    },
  );
  testWidgets(
    'Google location choice searches its coordinates and preserves filters',
    (tester) async {
      final places = AiPlaces();
      final state = await mount(tester, places: places);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      await openLocation(tester);
      await tester.enterText(
        find.byKey(const ValueKey('ai-location-search')),
        'النرجس',
      );
      await tester.pump(const Duration(milliseconds: 349));
      expect(places.searches, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(places.searches, ['النرجس']);
      expect(state.catalog.calls, hasLength(1));
      await tester.tap(find.widgetWithText(FilledButton, 'تأكيد الموقع'));
      await tester.pumpAndSettle();
      expect(find.byType(AiLocationSheet), findsNothing);
      expect(state.ai.sent, hasLength(1));
      expect(state.catalog.calls, hasLength(2));
      final query = state.catalog.calls.last.query;
      expect(query.origin, AiPlaces.destination.point);
      expect(query.nearby, isTrue);
      expect(query.text, isEmpty);
      expect(query.filters.maxPrice, 300);
      expect(query.filters.amenities, {'pool'});
      expect(state.catalog.calls.last.page, 1);
      expect(places.ended, 1);
    },
  );

  testWidgets(
    'Google suggestions ignore stale queries and sheet fits the keyboard',
    (tester) async {
      final places = AiPlaces();
      final old = Completer<List<PlaceSuggestion>>();
      places.pending['قديم'] = old;
      await mount(tester, places: places);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      await openLocation(tester);
      final field = find.byKey(const ValueKey('ai-location-search'));
      await tester.enterText(field, 'قديم');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(field, 'جديد');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      old.complete([const PlaceSuggestion(id: 'old', title: 'نتيجة قديمة')]);
      await tester.pumpAndSettle();
      expect(find.text('نتيجة قديمة'), findsNothing);
      expect(find.text('جديد'), findsNWidgets(2));
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(places.ended, 1);
    },
  );

  testWidgets(
    'Google search and resolution failures can retry without applying location',
    (tester) async {
      final places = AiPlaces()..failSearch = true;
      final state = await mount(tester, places: places);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      await openLocation(tester);
      await tester.enterText(
        find.byKey(const ValueKey('ai-location-search')),
        'النرجس',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        find.text(
          lookupAppLocalizations(
            const Locale('ar'),
          ).unableToSearchForPlacesPleaseTry,
        ),
        findsOneWidget,
      );
      places.failSearch = false;
      places.failResolve = true;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'تأكيد الموقع'));
      await tester.pumpAndSettle();
      expect(find.byType(AiLocationSheet), findsOneWidget);
      expect(state.catalog.calls, hasLength(1));
      places.failResolve = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'تأكيد الموقع'));
      await tester.pumpAndSettle();
      expect(state.catalog.calls, hasLength(2));
    },
  );
  testWidgets(
    'AI defaults to current origin, cannot disable radius, and pages preserve the boundary',
    (tester) async {
      final state = await mount(tester);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      expect(state.catalog.calls.single.query.nearby, isTrue);
      expect(state.catalog.calls.single.query.radius, 15);
      expect(state.catalog.calls.single.query.origin?.latitude, 24.75);
      state.ai.response = const AiReply('أبحث لك', true, {
        'use_location': false,
        'radius_km': 200,
      });
      await tester.enterText(find.byType(TextField), 'كل الأماكن');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.catalog.calls.last.query.nearby, isTrue);
      expect(state.catalog.calls.last.query.radius, 15);
      expect(state.catalog.calls.last.query.origin, isNotNull);
    },
  );

  testWidgets('unavailable location prevents unbounded catalog requests', (
    tester,
  ) async {
    final gps = AiTestLocation(available: false);
    final state = await mount(tester, location: gps);
    await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
    await tester.pumpAndSettle();
    expect(gps.calls, 1);
    expect(state.catalog.calls, isEmpty);
    expect(find.textContaining('ما لقيت تطابق'), findsNothing);
  });

  testWidgets(
    'named location is confirmed with Google before any AI or catalog request',
    (tester) async {
      final places = AiPlaces();
      final state = await mount(tester, places: places);
      await tester.enterText(
        find.byType(TextField),
        'نادي في جدة بحدود ٣٠٠ ريال',
      );
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(places.searches, ['جدة']);
      expect(find.widgetWithText(Card, 'جدة'), findsOneWidget);
      expect(state.ai.sent, isEmpty);
      expect(state.catalog.calls, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'تأكيد الموقع'));
      await tester.pumpAndSettle();
      expect(state.ai.sent, hasLength(1));
      expect(state.ai.sent.single['location'], isNotNull);
      expect(state.catalog.calls, hasLength(1));
      expect(
        state.catalog.calls.single.query.origin,
        AiPlaces.destination.point,
      );
      expect(state.catalog.calls.single.query.radius, lessThanOrEqualTo(15));
    },
  );

  testWidgets(
    'clarification does not trigger a catalog search or no-match message',
    (tester) async {
      final state = await mount(tester);
      state.ai.response = const AiReply(
        'أي رياضة تفضّل؟',
        false,
        {'booking_type': 'slots'},
        action: AiAction.askQuestion,
        questionField: 'category',
      );
      await tester.enterText(find.byType(TextField), 'أبي أحجز ملعب');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(find.text('أي رياضة تفضّل؟'), findsOneWidget);
      expect(state.catalog.calls, isEmpty);
      expect(find.textContaining('ما لقيت تطابق'), findsNothing);
      expect(find.text('وين تفضّل تتمرّن؟'), findsNothing);
    },
  );
  testWidgets(
    'short answers carry session history and the exact pending question',
    (tester) async {
      final state = await mount(tester);
      state.ai.response = const AiReply(
        'هل تفضّل قسم النساء',
        false,
        {'section': null},
        action: AiAction.askQuestion,
        questionField: 'section',
      );
      await tester.enterText(find.byType(TextField), 'أبي نادي');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      state.ai.response = const AiReply(
        'تم فهم تفضيلك',
        false,
        {},
        action: AiAction.showResults,
      );
      await tester.enterText(find.byType(TextField), 'نعم');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      final context = state.ai.contexts.last;
      expect(context.pendingQuestion?.field, 'section');
      expect(context.pendingQuestion?.text, 'هل تفضّل قسم النساء');
      expect(context.history.last['content'], 'هل تفضّل قسم النساء');
      expect(context.history.first['content'], 'أبي نادي');
      expect(state.catalog.calls, isEmpty);
    },
  );

  testWidgets(
    'a numeric budget answer updates filters directly and preserves period',
    (tester) async {
      final state = await mount(tester);
      state.ai.response = const AiReply(
        'كم ميزانيتك الشهرية',
        false,
        {
          'duration_days': 30,
          'booking_type': 'packages',
          'amenities': ['pool'],
        },
        action: AiAction.askQuestion,
        questionField: 'max_price',
      );
      await tester.enterText(find.byType(TextField), 'أبي اشتراك مع مسبح');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '٣٠٠');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.ai.sent, hasLength(1));
      expect(state.catalog.calls.single.query.filters.maxPrice, 300);
      expect(state.catalog.calls.single.query.filters.durationDays, 30);
      expect(state.catalog.calls.single.query.filters.amenities, {'pool'});
    },
  );

  testWidgets(
    'cancelled location request resumes its original message after confirmation',
    (tester) async {
      final places = AiPlaces();
      final state = await mount(tester, places: places);
      const original = 'نادي في جدة بحدود ٣٠٠ ريال';
      await tester.enterText(find.byType(TextField), original);
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(state.ai.sent, isEmpty);
      final resume = find.text('تأكيد الموقع وإكمال الطلب');
      await tester.ensureVisible(resume);
      await tester.tap(resume);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'تأكيد الموقع'));
      await tester.pumpAndSettle();
      expect(state.ai.texts, [original]);
      expect(state.catalog.calls.single.query.filters.maxPrice, 300);
      expect(
        state.catalog.calls.single.query.origin,
        AiPlaces.destination.point,
      );
      expect(find.text(original), findsOneWidget);
    },
  );

  testWidgets(
    'confirmed Google identity is retained across alternate spellings',
    (tester) async {
      final places = AiPlaces();
      final state = await mount(tester, places: places);
      await tester.enterText(find.byType(TextField), 'نادي في جدة');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'تأكيد الموقع'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'خله في مدينة جدة');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(find.byType(AiLocationSheet), findsNothing);
      expect(places.searches, ['جدة']);
      expect(state.ai.contexts.last.location?.id, 'جدة');
      expect(state.ai.contexts.last.location?.source, 'google');
      expect(state.catalog.calls.last.query.origin, AiPlaces.destination.point);
    },
  );

  testWidgets(
    'result-aware compare uses exact displayed positions without searching again',
    (tester) async {
      final state = await mount(tester, navigation: true);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      state.ai.response = const AiReply(
        'أقارن لك الثالث والأول',
        false,
        {},
        action: AiAction.comparePlaces,
        placeIds: ['venue-2', 'venue-0'],
      );
      await tester.enterText(find.byType(TextField), 'قارن الثالث والأول');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.ai.contexts.last.places[2].id, 'venue-2');
      expect(state.ai.contexts.last.total, 10);
      final comparison = find.byKey(const ValueKey('ai-inline-comparison'));
      await tester.scrollUntilVisible(
        comparison,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(
          of: comparison,
          matching: find.text(DemoVenueRepository.venues[2].name),
        ),
        findsOneWidget,
      );
      final full = find.text('قارن اختياراتي (2/2)');
      await tester.ensureVisible(full);
      await tester.pumpAndSettle();
      await tester.tap(full);
      await tester.pumpAndSettle();
      expect(find.byType(ComparisonResults), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CompareScreen)),
      );
      expect(container.read(comparisonProvider).map((v) => v.id), [
        'venue-2',
        'venue-0',
      ]);
      expect(state.catalog.calls, hasLength(1));
    },
  );

  testWidgets(
    'factual result answers retain pagination and refinements bypass the model',
    (tester) async {
      final state = await mount(tester);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      state.ai.response = const AiReply(
        'سعر الثاني ظاهر في بطاقته',
        false,
        {},
        action: AiAction.showResults,
      );
      await tester.enterText(find.byType(TextField), 'كم سعر الثاني');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.catalog.calls, hasLength(1));
      expect(
        state.ai.contexts.last.places[1].price,
        DemoVenueRepository.venues[1].price,
      );
      await tester.enterText(find.byType(TextField), 'الأعلى تقييمًا');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.ai.sent, hasLength(2));
      expect(state.catalog.calls.last.query.sort, VenueSort.rating);
      expect(state.catalog.calls.last.query.filters.maxPrice, 300);
      expect(state.catalog.calls.last.query.radius, 15);
    },
  );

  testWidgets(
    'no-match recovery removes one facility while preserving the rest',
    (tester) async {
      final state = await mount(tester);
      state.catalog.empty = true;
      state.ai.response = const AiReply('أبحث لك', true, {
        'max_price': 300,
        'duration_days': 30,
        'amenities': ['pool', 'sauna'],
      });
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      expect(find.textContaining('هالشروط مع بعض'), findsOneWidget);
      final removePool = find.text('بدون مسبح');
      await tester.ensureVisible(removePool);
      await tester.tap(removePool);
      await tester.pumpAndSettle();
      expect(state.catalog.calls.last.query.filters.amenities, {'sauna'});
      expect(state.catalog.calls.last.query.filters.maxPrice, 300);
      expect(state.catalog.calls.last.query.radius, 15);
      expect(state.ai.sent, hasLength(1));
    },
  );

  testWidgets('court discovery runs before date and time selection', (
    tester,
  ) async {
    final state = await mount(tester);
    state.ai.response = const AiReply(
      'أبحث عن ملاعب قريبة أول',
      true,
      {'booking_type': 'slots'},
      action: AiAction.searchPlaces,
      intent: 'book',
    );
    await tester.enterText(find.byType(TextField), 'أبي أحجز ملعب');
    await tester.tap(find.byTooltip('إرسال الرسالة'));
    await tester.pumpAndSettle();
    expect(state.catalog.calls.single.query.bookingType, 'slots');
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(
      find.text('كم ميزانيتك؟ اكتب المبلغ ومدة الباقة أو الحجز.'),
      findsNothing,
    );
  });
  testWidgets(
    'a parsed location request resumes after cancel without another model call',
    (tester) async {
      final places = AiPlaces();
      final state = await mount(tester, places: places);
      state.ai.response = const AiReply(
        'أكّد موقع جدة',
        false,
        {
          'location': 'جدة',
          'max_price': 500,
          'duration_days': 30,
          'amenities': ['pool'],
        },
        action: AiAction.confirmLocation,
        locationMode: 'named',
      );
      await tester.enterText(find.byType(TextField), 'خل البحث هناك');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.ai.sent, hasLength(1));
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      final resume = find.text('تأكيد الموقع وإكمال الطلب');
      await tester.ensureVisible(resume);
      await tester.tap(resume);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'تأكيد الموقع'));
      await tester.pumpAndSettle();
      expect(state.ai.sent, hasLength(1));
      expect(state.catalog.calls.single.query.filters.maxPrice, 500);
      expect(state.catalog.calls.single.query.filters.amenities, {'pool'});
      expect(state.catalog.calls.single.query.radius, 15);
    },
  );
  testWidgets(
    '20 percent budget button immediately sends the increased amount over HTTP',
    (tester) async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, endsWith('/ai/search'));
        requests.add(request.url.replace(queryParameters: request.bodyFields));
        return http.Response(
          jsonEncode({
            'data': [],
            'total': 0,
            'current_page': 1,
            'last_page': 1,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final catalog = HttpBudgetCatalog(
        ApiVenueRepository(
          client: client,
          baseUrl: 'https://example.test/api/v1',
        ),
      );
      final state = await mount(tester, catalogOverride: catalog);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      for (final budget in [360, 432]) {
        final increase = find.text('زيادة الميزانية ٢٠٪');
        await tester.scrollUntilVisible(
          increase,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(increase);
        await tester.pumpAndSettle();
        await tester.tap(increase);
        await tester.pumpAndSettle();
        expect(requests.last.queryParameters['max_price'], '$budget');
        expect(requests.last.queryParameters['page'], '1');
        expect(requests.last.queryParameters['duration_days'], '30');
        expect(requests.last.queryParameters['amenities[0]'], 'pool');
        expect(requests.last.queryParameters['radius_km'], '15.0');
      }
      expect(requests.map((r) => r.queryParameters['max_price']), [
        '300',
        '360',
        '432',
      ]);
      expect(state.ai.sent, hasLength(1));
      expect(
        find.textContaining('أبحث الآن من جديد بميزانية حتى ٤٣٢ ريال'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'location sheet has idle and no-results placeholders without technical instructions',
    (tester) async {
      final places = AiPlaces();
      places.pending['غير موجود'] = Completer<List<PlaceSuggestion>>()
        ..complete([]);
      await mount(tester, places: places);
      await tester.tap(find.text('نادي قريب مني بحدود ٣٠٠ ريال'));
      await tester.pumpAndSettle();
      await openLocation(tester);
      expect(find.byKey(const ValueKey('ai-location-empty')), findsOneWidget);
      expect(
        find.text('ابحث واختر موقعًا من اقتراحات Google Places'),
        findsNothing,
      );
      await tester.enterText(
        find.byKey(const ValueKey('ai-location-search')),
        'غير موجود',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('ai-location-no-results')),
        findsOneWidget,
      );
      expect(find.text('ما لقينا موقع بهذا الاسم'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'تأكيد الموقع'), findsNothing);
    },
  );
}
