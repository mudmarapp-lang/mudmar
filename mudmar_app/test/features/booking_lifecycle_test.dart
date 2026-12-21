import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/ai/ai_workspace.dart';
import 'package:mudmar_app/features/memberships/membership_screens.dart';
import 'package:mudmar_app/l10n/localization.dart';
import '../support/auth_fixture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/features/memberships/membership.dart';

Map<String, dynamic> snapshot(String type, {List<String> actions = const []}) =>
    {
      'id': 1,
      'type': type,
      'status': 'pending',
      'booking_status': 'confirmed',
      'payment_status': 'unpaid',
      'payment_method': 'pay_on_arrival',
      'access_status': 'payment_required',
      'allowed_actions': actions,
      'valid_from': '2026-01-01T00:00:00Z',
      'valid_until': '2026-02-01T00:00:00Z',
    };

void main() {
  for (final cancellable in [false, true]) {
    testWidgets(
      'AI booking actions honor cancellation permission: $cancellable',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWith(SignedInAuthController.new),
            authClientProvider.overrideWithValue(
              MockClient(
                (request) async => http.Response(
                  jsonEncode({
                    'data': [
                      {
                        ...snapshot(
                          'package',
                          actions: cancellable ? ['cancel'] : [],
                        ),
                        'place_id': 1,
                        'place': {'name': 'Venue'},
                      },
                    ],
                    'total': 1,
                    'last_page': 1,
                  }),
                  200,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        await container.read(authProvider.future);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: AiWorkspace(panel: AiPanel.bookings, onDeleted: (_) {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(TextButton, 'Cancel booking'),
          cancellable ? findsOneWidget : findsNothing,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'returning from customer details refreshes the selected filter without fetching all pages',
    (tester) async {
      var cancelled = false;
      final queries = <Map<String, String>>[];
      Map<String, dynamic> current() => {
        ...snapshot('package', actions: cancelled ? [] : ['cancel']),
        'place_id': 1,
        'reference': 'booking-one',
        'total_riyal': 200,
        'status': cancelled ? 'cancelled' : 'pending',
        'booking_status': cancelled ? 'cancelled' : 'pending',
        'access_status': cancelled ? 'revoked' : 'awaiting_confirmation',
        'place': {'name': 'Venue'},
      };
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const BookingsScreen()),
          GoRoute(
            path: '/memberships/:id',
            builder: (_, _) => const MembershipScreen(id: '1'),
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
                if (request.url.path.endsWith('/bookings')) {
                  queries.add(request.url.queryParameters);
                  return http.Response(
                    jsonEncode({
                      'data': cancelled ? [] : [current()],
                      'last_page': 1,
                    }),
                    200,
                  );
                }
                if (request.url.path.endsWith('/cancel')) cancelled = true;
                return http.Response(jsonEncode(current()), 200);
              }),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Pending'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Venue'));
      await tester.pumpAndSettle();
      final action = find.widgetWithText(OutlinedButton, 'Cancel booking');
      await tester.scrollUntilVisible(
        action,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(queries.where((q) => q['status'] == 'pending').length, 2);
      expect(queries.every((q) => q['page'] == '1'), isTrue);
      expect(find.text('Venue'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final type in ['slot', 'package']) {
    testWidgets('$type cancels through the shared backend action', (
      tester,
    ) async {
      var cancelled = false;
      var writes = 0;
      Map<String, dynamic> current() => {
        ...snapshot(type, actions: cancelled ? [] : ['cancel']),
        'place_id': 1,
        'reference': 'booking-one',
        'confirmation_method': 'whatsapp',
        'booking_status': cancelled ? 'cancelled' : 'pending',
        'status': cancelled ? 'cancelled' : 'pending',
        'access_status': cancelled ? 'revoked' : 'awaiting_confirmation',
        'total_riyal': 200,
        'place': {'name': 'Venue'},
      };
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const MembershipScreen(id: '1'),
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
                if (request.url.path.endsWith('/cancel')) {
                  expect(request.method, 'POST');
                  cancelled = true;
                  writes++;
                }
                return http.Response(jsonEncode(current()), 200);
              }),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Pay on arrival'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Pay on arrival'), findsOneWidget);
      final action = find.widgetWithText(OutlinedButton, 'Cancel booking');
      await tester.scrollUntilVisible(
        action,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
      await tester.pumpAndSettle();
      expect(writes, 1);
      await tester.scrollUntilVisible(
        find.text('Cancelled'),
        -300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Cancelled'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Cancel booking'),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
    test('$type uses authoritative lifecycle and actions', () {
      final booking = Membership(snapshot(type, actions: ['show_qr']));
      expect(booking.bookingState, 'confirmed');
      expect(booking.pending, isFalse);
      expect(booking.expired, isFalse);
      expect(booking.active, isFalse);
      expect(booking.canShowQr, isTrue);
      expect(booking.canPay, isFalse);
      expect(booking.start, DateTime.utc(2026));
    });
    test('$type cannot show QR after backend removes permission', () {
      final data = snapshot(type)..['access_status'] = 'revoked';
      expect(Membership(data).canShowQr, isFalse);
    });
    test(
      '$type supports pending payment checks independently of booking expiry',
      () {
        final data = snapshot(type, actions: ['check_payment'])
          ..['booking_status'] = 'expired'
          ..['payment_status'] = 'processing';
        final booking = Membership(data);
        expect(booking.expired, isTrue);
        expect(booking.canCheckPayment, isTrue);
        expect(booking.canPay, isFalse);
        expect(booking.canShowQr, isFalse);
      },
    );
    test('$type is active only when entry is available', () {
      final data = snapshot(type, actions: ['show_qr'])
        ..['access_status'] = 'available'
        ..['payment_status'] = 'paid';
      expect(Membership(data).active, isTrue);
    });
  }
}
