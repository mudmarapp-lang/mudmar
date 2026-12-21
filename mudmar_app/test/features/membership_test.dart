import 'dart:async';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mudmar_app/l10n/localization.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudmar_app/features/memberships/online_payment.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/memberships/checkout_screen.dart';
import 'package:mudmar_app/features/memberships/slot_checkout_screen.dart';
import 'package:mudmar_app/features/memberships/membership.dart';
import 'package:mudmar_app/features/memberships/membership_screens.dart';
import 'package:mudmar_app/features/memberships/membership_widgets.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/domain/place_details.dart';
import '../support/auth_fixture.dart';

Map<String, dynamic> booking(String status, [int id = 1]) => {
  'id': id,
  'reference': 'MD–2048',
  'type': 'package',
  'place_id': 1,
  'status': status,
  'total_riyal': 299,
  'confirmation_method': 'whatsapp',
  'created_at': '2026-12-01T12:00:00+03:00',
  'place': {'name': 'وقت اللياقة — الياسمين', 'whatsapp': '+966511111111'},
  'package_booking': {
    'name_snapshot': 'الاشتراك الشهري',
    'validity_days_snapshot': 30,
    if (status == 'confirmed' || status == 'expired')
      'customer_package': {
        'status': status == 'expired' ? 'expired' : 'active',
        'activated_at': '2026-12-01T00:00:00+03:00',
        'expires_at': status == 'expired'
            ? '2026-12-02T00:00:00+03:00'
            : '2099-12-31T00:00:00+03:00',
      },
  },
};
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'payment options persist across checkouts for seven days after success',
    () async {
      var calls = 0;
      Future<bool> readOptions() async {
        final container = ProviderContainer.test(
          overrides: [
            authProvider.overrideWith(SignedInAuthController.new),
            authClientProvider.overrideWithValue(
              MockClient((request) async {
                calls++;
                if (calls == 1) return http.Response('{}', 503);
                return http.Response(jsonEncode({'online': calls == 2}), 200);
              }),
            ),
          ],
        );
        return container.read(onlinePaymentProvider.future);
      }

      await expectLater(readOptions(), throwsA(isA<AuthFailure>()));
      expect(await readOptions(), isTrue);
      expect(await readOptions(), isTrue);
      expect(calls, 2);
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getKeys().singleWhere(
        (key) => key.startsWith('payment-options:'),
      );
      await prefs.setString(
        key,
        jsonEncode({
          'online': true,
          'savedAt': DateTime.now()
              .subtract(const Duration(days: 7))
              .millisecondsSinceEpoch,
        }),
      );
      expect(await readOptions(), isFalse);
      expect(await readOptions(), isFalse);
      expect(calls, 3);
    },
  );

  setUpAll(() async {
    final fonts = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await fonts.load();
  });
  Future<void> launch(
    WidgetTester tester,
    Widget screen,
    Future<http.Response> Function(http.Request) handler, {
    bool settle = true,
    double width = 390,
    bool online = false,
    String locale = 'ar',
    double textScale = 1,
  }) async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        GoRoute(
          path: '/second-bookings',
          builder: (_, _) => const BookingsScreen(),
        ),
        GoRoute(
          path: '/memberships/:id/submitted',
          builder: (_, state) => MembershipScreen(
            id: state.pathParameters['id']!,
            submitted: state.extra as Membership,
          ),
        ),
        GoRoute(
          path: '/memberships/:id',
          builder: (_, state) =>
              MembershipScreen(id: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(SignedInAuthController.new),
          authClientProvider.overrideWithValue(
            MockClient((request) async {
              if (request.url.path.endsWith('/payment-options')) {
                return http.Response(jsonEncode({'online': online}), 200);
              }
              return handler(request);
            }),
          ),
        ],
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp.router(
            theme: AppTheme.light,
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (Platform.environment['CAPTURE_MEMBERSHIPS'] != '1') return;
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      final image = await boundary.toImage(
        pixelRatio: name == 'ticket' ? 3 : 1,
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '/tmp/membership_$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  http.Response json(Object data, [int status = 200]) => http.Response(
    jsonEncode(data),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  const place = Venue(
    id: '1',
    name: 'وقت اللياقة — الياسمين',
    district: 'الياسمين',
    price: 299,
    rating: null,
    distance: null,
    image: '',
    whatsapp: '+966511111111',
  );
  const selection = MembershipCheckout(
    place,
    PlacePackage(id: '2', name: 'الاشتراك الشهري', price: 299, days: 30),
  );

  final slot = PlaceSlot(
    DateTime.parse('2030-12-09T18:00:00+03:00'),
    DateTime.parse('2030-12-09T19:00:00+03:00'),
    120,
    true,
  );
  final slotSelection = SlotCheckout(
    place,
    const PlaceResource('3', 'ملعب ١', [60]),
    slot,
  );
  Map<String, dynamic> slotBooking() => {
    'id': 42,
    'reference': 'slot-review',
    'place_id': 1,
    'type': 'slot',
    'status': 'pending',
    'total_riyal': 120,
    'place': {'name': place.name},
    'slot_booking': {
      'starts_at': slot.start.toIso8601String(),
      'ends_at': slot.end.toIso8601String(),
      'resource': {'name': 'ملعب ١'},
    },
  };
  testWidgets('online package checkout opens confirmed details after payment', (
    tester,
  ) async {
    final requests = <String>[];
    final paid = {...booking('confirmed'), 'confirmation_method': 'online'};
    await launch(tester, const CheckoutScreen(selection: selection), (
      request,
    ) async {
      final path = request.url.path;
      requests.add(path);
      if (path.endsWith('/bookings')) {
        expect(jsonDecode(request.body)['confirmation_method'], 'online');
        return json(booking('pending'), 201);
      }
      if (path.endsWith('/checkout')) {
        return json({'reference': 'abc', 'checkout_url': null});
      }
      if (path.endsWith('/check')) {
        return json({'status': 'paid', 'confirmed': true});
      }
      return json(paid);
    }, online: true);
    expect(find.text(selection.package.name), findsOneWidget);
    expect(find.text('مدة الاشتراك'), findsOneWidget);
    await capture(tester, 'package_card');
    expect(
      tester.getTopLeft(find.text('الدفع عبر البطاقة').first).dy,
      lessThan(tester.getTopLeft(find.text('الدفع عند الوصول')).dy),
    );
    for (final scheme in ['Mada', 'Visa', 'Mastercard', 'Google Pay']) {
      expect(find.bySemanticsLabel(scheme), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Apple Pay'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'الدفع عبر البطاقة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('جارٍ التحقق من الدفع'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(requests, contains('/api/v1/payments/abc/check'));
    expect(find.text('نشط'), findsOneWidget);
  });

  testWidgets(
    'iOS shows Apple Pay and hides Google Pay',
    (tester) async {
      await launch(
        tester,
        SlotCheckoutScreen(selection: slotSelection),
        (request) async => json(slotBooking()),
        online: true,
      );
      expect(find.bySemanticsLabel('Apple Pay'), findsOneWidget);
      expect(find.bySemanticsLabel('Google Pay'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('slot defaults to card and allows switching to arrival', (
    tester,
  ) async {
    await launch(
      tester,
      SlotCheckoutScreen(selection: slotSelection),
      (request) async => json(slotBooking()),
      online: true,
    );
    expect(
      find.widgetWithText(FilledButton, 'الدفع عبر البطاقة'),
      findsOneWidget,
    );
    expect(find.byType(SwitchListTile), findsNothing);
    await capture(tester, 'slot_card');
    final arrival = find.text('الدفع عند الوصول');
    await tester.ensureVisible(arrival);
    await tester.tap(arrival);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'إرسال الطلب'), findsOneWidget);
  });

  testWidgets('slot checkout submits a pending request with a safe retry', (
    tester,
  ) async {
    final reservations = <Map<String, dynamic>>[];
    await launch(tester, SlotCheckoutScreen(selection: slotSelection), (
      request,
    ) async {
      if (request.method == 'GET') return json(slotBooking());
      expect(request.url.path, endsWith('/bookings'));
      reservations.add(jsonDecode(request.body) as Map<String, dynamic>);
      return reservations.length == 1
          ? json({'message': 'تعذر الاتصال'}, 500)
          : json({'id': 42, 'total_riyal': 120}, 201);
    });
    expect(find.text('ملعب ١'), findsOneWidget);
    expect(find.text('١٨:٠٠ — ١٩:٠٠'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'حجز مسائي');
    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.tap(find.widgetWithText(FilledButton, 'إرسال الطلب'));
      await tester.pumpAndSettle();
    }
    expect(reservations.length, 2);
    expect(reservations[0], reservations[1]);
    expect(reservations[0]['resource_id'], 3);
    expect(reservations[0]['starts_at'], '2030-12-09T15:00:00.000Z');
    expect(reservations[0]['duration_minutes'], 60);
    expect(reservations[0]['expected_price_riyal'], 120);
    expect(reservations[0]['notes'], 'حجز مسائي');
    expect(find.text('بانتظار التأكيد'), findsOneWidget);
    expect(find.text('تفاصيل الحجز'), findsOneWidget);
    expect(find.textContaining('لن يبدأ الاشتراك'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('unavailable slot remains on checkout without confirming', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await launch(tester, SlotCheckoutScreen(selection: slotSelection), (
      request,
    ) async {
      requests.add(request);
      return json({'message': 'الفترة محجوزة. اختر موعدًا آخر.'}, 422);
    }, width: 320);
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(requests.length, 1);
    expect(find.text('الفترة محجوزة. اختر موعدًا آخر.'), findsOneWidget);
    expect(find.text('حجزك مؤكد'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('changed server price prevents booking submission', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await launch(tester, SlotCheckoutScreen(selection: slotSelection), (
      request,
    ) async {
      requests.add(request);
      return json({'message': 'تغيّر سعر الفترة. اختر الموعد مرة أخرى.'}, 422);
    });
    await tester.tap(find.widgetWithText(FilledButton, 'إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(requests.length, 1);
    expect(find.textContaining('تغيّر سعر الفترة'), findsOneWidget);
    expect(find.text('تفاصيل الحجز'), findsNothing);
  });
  testWidgets('checkout retries the same pending request without activation', (
    tester,
  ) async {
    final bodies = <Map<String, dynamic>>[];
    await launch(tester, const CheckoutScreen(selection: selection), (
      request,
    ) async {
      expect(request.method, 'POST');
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return bodies.length == 1
          ? json({'message': 'حاول مجددًا'}, 500)
          : json(booking('pending'), 201);
    });
    await capture(tester, 'checkout_whatsapp');
    await tester.tap(find.text('الدفع عند الوصول'));
    await tester.pumpAndSettle();
    await capture(tester, 'checkout_cash');
    await tester.enterText(find.byType(TextField), 'زيارة مسائية');
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(bodies.length, 2);
    expect(bodies[0], bodies[1]);
    expect(bodies[0]['confirmation_method'], 'pay_on_arrival');
    expect(bodies[0]['expected_price_riyal'], selection.package.price);
    expect(bodies[0]['notes'], 'زيارة مسائية');
    expect(find.text('تم إرسال طلبك'), findsOneWidget);
    expect(find.text('بانتظار تأكيد المكان'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final type in ['package', 'slot']) {
    testWidgets('pending $type can choose online checkout', (tester) async {
      var attempts = 0;
      await launch(tester, const MembershipScreen(id: '1'), (request) async {
        if (request.method == 'POST') {
          expect(request.url.path, endsWith('/bookings/1/checkout'));
          attempts++;
          return json({}, 503);
        }
        return json({
          ...booking('pending'),
          'type': type,
          'confirmation_method': 'pay_on_arrival',
          if (type == 'slot')
            'slot_booking': {
              'starts_at': '2099-01-02T12:00:00Z',
              'ends_at': '2099-01-02T13:00:00Z',
              'hold_expires_at': '2099-01-01T12:00:00Z',
            },
        });
      }, online: true);
      final action = find.text('ادفع إلكترونيًا لتأكيد الحجز');
      expect(action, findsOneWidget);
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await capture(tester, 'pay_$type');
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(attempts, 0);
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(attempts, 1);
    });
  }

  for (final status in ['pending', 'confirmed', 'cancelled', 'expired']) {
    testWidgets('$status detail renders at normal and narrow phone widths', (
      tester,
    ) async {
      for (final width in [390.0, 320.0]) {
        await launch(
          tester,
          const MembershipScreen(id: '1'),
          (_) async => json(booking(status)),
          width: width,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('تفاصيل الحجز'), findsOneWidget);
        if (status == 'pending') {
          expect(find.text('عرض بطاقة الدخول'), findsNothing);
        }
        if (width == 390) await capture(tester, status);
      }
    });
  }
  for (final type in ['package', 'slot']) {
    for (final locale in ['ar', 'en']) {
      testWidgets('$type details share sections and gate passes in $locale', (
        tester,
      ) async {
        for (final status in [
          'pending',
          'confirmed',
          'expired',
          'cancelled',
          'completed',
        ]) {
          var accessCalls = 0;
          await launch(
            tester,
            const MembershipScreen(id: '1'),
            (request) async {
              if (request.url.path.endsWith('/access')) {
                accessCalls++;
                return json({'code': 'MD-8K42'});
              }
              if (request.url.path.endsWith('/wallet')) {
                return json({'eligible': false});
              }
              return json({
                ...booking(status),
                'type': type,
                'notes': 'Evening visit',
                if (type == 'slot')
                  'slot_booking': {
                    'starts_at': status == 'expired'
                        ? '2020-01-02T12:00:00Z'
                        : '2099-01-02T12:00:00Z',
                    'ends_at': status == 'expired'
                        ? '2020-01-02T13:00:00Z'
                        : '2099-01-02T13:00:00Z',
                    'resource': {'name': 'Court 1'},
                  },
              });
            },
            width: 320,
            locale: locale,
            textScale: 1.4,
          );
          final l = AppLocalizations.of(
            tester.element(find.byType(MembershipScreen)),
          )!;
          expect(find.text(l.bookingDetails), findsOneWidget);
          expect(find.byType(BookingStatusCard), findsOneWidget);
          final expectedStatus = switch (status) {
            'confirmed' => type == 'package' ? l.active : l.confirmed,
            'expired' => l.expired,
            'cancelled' => l.bookingCancelled,
            'completed' => l.completed,
            _ => l.awaitingConfirmation,
          };
          expect(find.text(expectedStatus), findsOneWidget);
          final section = find.text(l.paymentDetails);
          await tester.scrollUntilVisible(
            section,
            240,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(l.paymentMethod), findsOneWidget);
          expect(find.text(l.total), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text(l.directionsToTheVenue),
            240,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Evening visit'), findsOneWidget);
          expect(accessCalls, status == 'confirmed' ? 1 : 0);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('ticket enlarges and copies only the issued entry code', (
    tester,
  ) async {
    const code = 'MD-4A12BEF87901';
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await launch(tester, const MembershipScreen(id: '1'), (request) async {
      if (request.url.path.endsWith('/access')) return json({'code': code});
      if (request.url.path.endsWith('/wallet')) {
        return json({'eligible': false});
      }
      return json(booking('confirmed'));
    });
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('MD–2048'), findsNothing);
    await capture(tester, 'ticket');
    await tester.tap(find.text(code));
    await tester.pump();
    expect(copied, code);
    await tester.tap(find.byType(QrImageView));
    await tester.pumpAndSettle();
    final enlarged = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(QrImageView),
    );
    expect(tester.getSize(enlarged).width, greaterThan(200));
    expect(find.text('MD–2048'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('ticket retries missing pass without encoding the booking UUID', (
    tester,
  ) async {
    var attempts = 0;
    await launch(
      tester,
      const MembershipScreen(id: '1'),
      (request) async {
        if (request.url.path.endsWith('/access')) {
          return json(++attempts == 1 ? {} : {'code': 'MD-4A12BEF87901'});
        }
        if (request.url.path.endsWith('/wallet')) {
          return json({'eligible': false});
        }
        return json({
          ...booking('confirmed'),
          'reference': '00000000-0000-4000-8000-000000000001',
        });
      },
      width: 320,
      textScale: 1.4,
    );
    expect(find.byType(QrImageView), findsNothing);
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('entry card requires active membership and server issued code', (
    tester,
  ) async {
    for (final status in ['pending', 'confirmed']) {
      var accessCalls = 0;
      await launch(tester, const MembershipScreen(id: '1', access: true), (
        request,
      ) async {
        if (request.url.path.endsWith('/access')) {
          accessCalls++;
          return json({'code': 'MD-8K42'});
        }
        return json(booking(status));
      });
      expect(accessCalls, status == 'confirmed' ? 1 : 0);
      expect(
        find.text('MD-8K42'),
        status == 'confirmed' ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byType(QrImageView),
        status == 'confirmed' ? findsOneWidget : findsNothing,
      );
      if (status == 'confirmed') {
        await capture(tester, 'access');
      }
    }
  });
  testWidgets(
    'next confirmed slot appears once with gated pass and directions',
    (tester) async {
      final upcoming = {
        ...slotBooking(),
        'payment_status': 'unpaid',
        'status': 'confirmed',
        'allowed_actions': <String>[],
        'valid_from': '2099-12-21T15:00:00Z',
        'valid_until': '2099-12-21T16:00:00Z',
      };
      await launch(tester, const BookingsScreen(), (request) async {
        final featured = request.url.queryParameters['status'] == 'upcoming';
        return json({
          'data': [upcoming, if (!featured) booking('expired')],
          'last_page': 1,
          'total': featured ? 1 : 2,
        });
      });
      expect(find.text('غير مدفوع'), findsOneWidget);
      expect(find.text('حجزك القادم'), findsOneWidget);
      expect(find.text('ملعب ١'), findsOneWidget);
      expect(find.text('عرض بطاقة الدخول'), findsNothing);
      expect(find.byIcon(Icons.directions_outlined), findsOneWidget);
      expect(find.text('تجديد الاشتراك'), findsOneWidget);
      final renew = find.ancestor(
        of: find.text('تجديد الاشتراك'),
        matching: find.byWidgetPredicate((widget) => widget is TextButton),
      );
      expect(
        tester.getTopLeft(renew).dx,
        tester.getTopLeft(find.byType(Divider).first).dx,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'first frame shows shimmer until the server confirms an empty list',
    (tester) async {
      final response = Completer<http.Response>();
      await launch(
        tester,
        const BookingsScreen(),
        (_) => response.future,
        settle: false,
      );
      for (var i = 0; i < 3; i++) {
        expect(find.byType(BookingsShimmer), findsOneWidget);
        expect(find.text('اشتراكك الأول ينتظرك'), findsNothing);
        await tester.pump(const Duration(milliseconds: 16));
      }
      response.complete(json({'data': [], 'last_page': 1}));
      await tester.pumpAndSettle();
      expect(find.byType(BookingsShimmer), findsNothing);
      expect(find.text('اشتراكك الأول ينتظرك'), findsOneWidget);
    },
  );

  for (final (payment, label) in [
    ('unpaid', 'Unpaid'),
    ('partial', 'Partially paid'),
    ('processing', 'Payment processing'),
    ('failed', 'Payment failed'),
    ('paid', null),
    ('refunded', null),
    (null, null),
  ]) {
    testWidgets('active membership payment badge for $payment', (tester) async {
      await launch(
        tester,
        const BookingsScreen(),
        (request) async => json({
          'data': request.url.queryParameters['status'] == 'upcoming'
              ? []
              : [
                  {...booking('confirmed'), 'payment_status': payment},
                  {...booking('expired', 2), 'payment_status': 'unpaid'},
                  {...booking('pending', 3), 'payment_status': 'unpaid'},
                ],
          'last_page': 1,
        }),
        locale: 'en',
        width: 320,
      );
      expect(
        find.byIcon(Icons.credit_card_rounded),
        label == null ? findsNothing : findsOneWidget,
      );
      if (label != null) expect(find.text(label), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('booking cards distinguish slots and memberships', (
    tester,
  ) async {
    await launch(
      tester,
      const BookingsScreen(),
      (request) async => json({
        'data': [slotBooking(), booking('pending')],
        'last_page': 1,
      }),
    );
    expect(find.text('حجز موعد'), findsOneWidget);
    expect(find.text('اشتراك'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'list loads later pages on scroll and sends filter on every page',
    (tester) async {
      final calls = <Uri>[];
      await launch(tester, const BookingsScreen(), (request) async {
        if (request.url.queryParameters['status'] == 'upcoming') {
          expect(request.url.queryParameters['per_page'], '1');
          return json({'data': [], 'last_page': 1});
        }
        calls.add(request.url);
        final page = int.parse(request.url.queryParameters['page']!);
        return json({
          'data': List.generate(
            10,
            (i) => booking('pending', (page - 1) * 10 + i + 1),
          ),
          'last_page': 2,
        });
      });
      expect(calls.length, 1);
      await tester.drag(find.byType(ListView), const Offset(0, -2400));
      await tester.pumpAndSettle();
      expect(calls.length, 2);
      expect(calls.last.queryParameters['page'], '2');
      expect(calls.last.queryParameters['status'], 'all');
      await tester.drag(find.byType(ListView), const Offset(0, 5000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('نشط'));
      await tester.pumpAndSettle();
      expect(calls.last.queryParameters['status'], 'active');
      expect(calls.last.queryParameters['page'], '1');
      expect(tester.takeException(), isNull);
      await capture(tester, 'list');
    },
  );
  testWidgets('stacked booking screens keep independent filters and pages', (
    tester,
  ) async {
    final calls = <Uri>[];
    await launch(tester, const BookingsScreen(), (request) async {
      if (request.url.queryParameters['status'] == 'upcoming') {
        expect(request.url.queryParameters['per_page'], '1');
        return json({'data': [], 'last_page': 1});
      }
      calls.add(request.url);
      final current = int.parse(request.url.queryParameters['page']!);
      return json({
        'data': List.generate(
          10,
          (i) => booking('pending', (current - 1) * 10 + i + 1),
        ),
        'last_page': 2,
      });
    });
    final router = GoRouter.of(tester.element(find.byType(BookingsScreen)));
    expect(calls.map((uri) => uri.queryParameters['page']), ['1']);
    router.push<void>('/second-bookings');
    await tester.pumpAndSettle();
    expect(calls.map((uri) => uri.queryParameters['page']), ['1', '1']);
    expect(calls.last.queryParameters['status'], 'all');
    await tester.tap(find.text('نشط'));
    await tester.pumpAndSettle();
    expect(calls.last.queryParameters['status'], 'active');
    expect(calls.last.queryParameters['page'], '1');
    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pumpAndSettle();
    expect(calls.last.queryParameters['status'], 'active');
    expect(calls.last.queryParameters['page'], '2');
    router.pop();
    await tester.pumpAndSettle();
    final previousCalls = calls.length;
    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pumpAndSettle();
    expect(calls.length, previousCalls + 1);
    expect(calls.last.queryParameters['status'], 'all');
    expect(calls.last.queryParameters['page'], '2');
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty list offers discovery', (tester) async {
    await launch(
      tester,
      const BookingsScreen(),
      (_) async => json({'data': [], 'last_page': 1}),
    );
    expect(find.text('اشتراكك الأول ينتظرك'), findsOneWidget);
    expect(find.text('اكتشف الأماكن'), findsOneWidget);
    await capture(tester, 'empty');
  });
  for (final method in ['whatsapp', 'pay_on_arrival']) {
    testWidgets('$method submitted confirmation', (tester) async {
      await launch(
        tester,
        MembershipScreen(
          id: '1',
          submitted: Membership({
            ...booking('pending'),
            'confirmation_method': method,
          }),
        ),
        (_) async => json(booking('pending')),
      );
      expect(tester.takeException(), isNull);
      await capture(tester, 'submitted_$method');
    });
  }
}
