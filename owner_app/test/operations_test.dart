import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/features/operations/operations_screens.dart';
import 'access_flow_test.dart' show mount;
import 'owner_context_test.dart' show identity, org, access, place;
import 'stage_two_support.dart' show tapText;
import 'support.dart';

Map<String, Object?> booking() => {
  'can_check_in': true,
  'id': 7,
  'place_id': 8,
  'organization_id': 1,
  'reference': 'booking-seven',
  'place_name': 'Court 8',
  'customer_name': 'Customer',
  'customer_phone': '0551234567',
  'resource_name': 'Padel 1',
  'package_name': null,
  'type': 'slot',
  'status': 'confirmed',
  'payment_state': 'paid',
  'total_riyal': 120,
  'collected_riyal': 120,
  'outstanding_riyal': 0,
  'starts_at': '2026-12-16T18:00:00+03:00',
  'ends_at': '2026-12-16T19:00:00+03:00',
};
Map<String, Object?> dashboard({bool financial = true}) => {
  'bookings': {'total': 24, 'slots': 18, 'packages': 6},
  'financial': financial
      ? {
          'confirmed_value_riyal': 3840,
          'collected_riyal': 2960,
          'outstanding_riyal': 880,
        }
      : null,
  'pending_requests': 5,
  'financial_scope_is_partial': false,
  'abilities': {'manual_booking': true, 'check_in': true, 'requests': true},
  'next_booking': booking(),
};
http.Response base(http.Request request) {
  final path = request.url.path;
  if (path.endsWith('/me')) return jsonResponse(identity);
  if (path.endsWith('/access')) {
    return jsonResponse({
      ...access(1),
      'permissions': [
        'places.view',
        'bookings.view',
        'bookings.manage',
        'payments.view',
        'checkins.manage',
      ],
    });
  }
  if (path.endsWith('/organizations')) return jsonResponse(envelope([org(1)]));
  if (path.endsWith('/dashboard')) return jsonResponse(dashboard());
  if (path.endsWith('/places')) return jsonResponse(envelope([place(8)]));
  if (path.endsWith('/bookings/7')) return jsonResponse(booking());
  return http.Response('', 404);
}

void main() {
  testWidgets(
    'home displays server totals and next booking and navigates to real booking detail',
    (tester) async {
      await mount(tester, (r) async => base(r));
      expect(find.text('3,840 SAR'), findsOneWidget);
      expect(find.text('2,960'), findsOneWidget);
      expect(find.text('5 requests awaiting you'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(BookingCard),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byType(BookingCard), findsOneWidget);
      await tester.ensureVisible(find.byType(BookingCard));
      await tester.tap(find.byType(BookingCard));
      await tester.pumpAndSettle();
      expect(find.text('Booking details'), findsOneWidget);
      expect(find.text('Customer'), findsOneWidget);
    },
  );

  testWidgets(
    'home preserves selected organization on refresh and hides unavailable finance',
    (tester) async {
      final calls = <http.Request>[];
      await mount(tester, (r) async {
        calls.add(r);
        if (r.url.path.endsWith('/dashboard')) {
          return jsonResponse(dashboard(financial: false));
        }
        return base(r);
      });
      expect(find.text('3,840 SAR'), findsNothing);
      expect(find.text('—'), findsWidgets);
      await tester.tap(find.text('All organizations ⌄'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose an organization'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Organization 1'));
      await tester.pumpAndSettle();
      expect(
        calls
            .lastWhere((r) => r.url.path.endsWith('/dashboard'))
            .url
            .queryParameters['organization_id'],
        '1',
      );
    },
  );

  testWidgets(
    'request acceptance uses owner endpoint and reflects the authoritative result',
    (tester) async {
      final entry = <String, Object?>{
        'id': 3,
        'place_id': 8,
        'place_name': 'Court 8',
        'customer_name': 'Customer',
        'type': 'package',
        'status': 'pending',
        'quoted_price_riyal': 120,
        'notes': 'Evening',
      };
      final writes = <http.Request>[];
      final container = await mount(tester, (r) async {
        if (r.url.path.endsWith('/booking-requests/3/accept')) {
          writes.add(r);
          return jsonResponse({
            ...entry,
            'status': 'accepted',
            'booking_id': 7,
          });
        }
        if (r.url.path.endsWith('/booking-requests/3')) {
          return jsonResponse(entry);
        }
        return base(r);
      });
      container.read(routerProvider).go('/requests/3');
      await tester.pumpAndSettle();
      await tapText(tester, 'Accept request');
      expect(writes.length, 1);
      expect(find.text('Accepted'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Booking details'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'manual package booking quotes server price and reuses the same command on a network retry',
    (tester) async {
      final writes = <Map<String, dynamic>>[];
      final container = await mount(tester, (r) async {
        if (r.url.path.endsWith('/booking-options/packages')) {
          return jsonResponse(
            envelope([
              {
                'id': 4,
                'place_id': 8,
                'name': 'Monthly',
                'benefit_type': 'period_access',
                'price_riyal': 200,
                'validity_days': 30,
                'is_active': true,
              },
            ]),
          );
        }
        if (r.url.path.endsWith('/quote')) {
          return jsonResponse({'price_riyal': 200, 'currency': 'SAR'});
        }
        if (r.method == 'POST' && r.url.path.endsWith('/places/8/bookings')) {
          writes.add(jsonDecode(r.body) as Map<String, dynamic>);
          if (writes.length == 1) throw http.ClientException('offline');
          return jsonResponse({
            ...booking(),
            'type': 'package',
            'total_riyal': 200,
            'payment_state': 'unpaid',
          }, 201);
        }
        return base(r);
      });
      container.read(routerProvider).go('/manual-booking');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('manual-place')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Court 8 · Riyadh'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('manual-customer')), 'Guest');
      await tester.enterText(
        find.byKey(const Key('manual-phone')),
        '0551234567',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Packages'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Packages'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Continue to booking selection');
      await tapText(tester, 'Choose a package');
      await tapText(tester, 'Monthly · 200 SAR');
      await tapText(tester, 'Review booking');
      await tapText(tester, 'Confirm booking');
      expect(writes.length, 1);
      await tapText(tester, 'Try again');
      expect(writes.length, 2);
      expect(writes[1], writes[0]);
      expect(writes[0]['expected_price_riyal'], 200);
      expect(writes[0].containsKey('status'), isFalse);
      expect(find.text('Booking details'), findsOneWidget);
    },
  );

  testWidgets(
    'manual checkin blocks unpaid result and only submits an eligible confirmation',
    (tester) async {
      var eligible = false;
      var writes = 0;
      final container = await mount(tester, (r) async {
        if (r.url.path.endsWith('/checkins/resolve')) {
          return jsonResponse({
            'booking': booking(),
            'eligible': eligible,
            'reason': eligible ? null : 'unpaid',
          });
        }
        if (r.method == 'POST' && r.url.path.endsWith('/checkins')) {
          writes++;
          return jsonResponse({
            'id': 9,
            'status': 'checked_in',
            'checked_in_at': '2026-12-16T18:00:00+03:00',
          }, 201);
        }
        return base(r);
      });
      container.read(routerProvider).go('/check-in');
      await tester.pumpAndSettle();
      await tapText(tester, 'Enter booking reference manually');
      await tester.enterText(
        find.byKey(const Key('checkin-code')),
        'booking-seven',
      );
      await tapText(tester, 'Find booking');
      await tapText(tester, 'Court 8 · Riyadh');
      expect(
        find.text('The amount due has not been collected.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm check-in'),
            )
            .onPressed,
        isNull,
      );
      expect(writes, 0);
      await tapText(tester, 'Enter another booking reference');
      eligible = true;
      await tester.enterText(
        find.byKey(const Key('checkin-code')),
        'booking-seven',
      );
      await tapText(tester, 'Find booking');
      await tapText(tester, 'Confirm check-in');
      expect(writes, 1);
      expect(find.text('Checked in'), findsWidgets);
    },
  );

  testWidgets(
    'Arabic home supports large text without overflow with all five destinations',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await mount(tester, (r) async => base(r), arabic: true);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(tester.takeException(), isNull);
    },
  );
}
