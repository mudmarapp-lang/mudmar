import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/features/operations/operations_repository.dart';
import 'access_flow_test.dart' show mount;
import 'operations_test.dart' show base, booking, dashboard;
import 'package:mudmar_owner/features/operations/operation_widgets.dart'
    show BookingCard;
import 'stage_two_support.dart' show tapText;
import 'support.dart';

void main() {
  test('owner actions use the lifecycle contract instead of legacy flags', () {
    final data = {
      ...booking(),
      'booking_status': 'expired',
      'payment_status': 'processing',
      'allowed_actions': <String>[],
      'can_confirm': true,
      'can_check_in': true,
      'access_status': 'expired',
    };
    final result = OperationalBooking.fromJson(data);
    expect(result.status, 'expired');
    expect(result.paymentState, 'processing');
    expect(result.canConfirm, isFalse);
    expect(result.canCheckIn, isFalse);
  });

  testWidgets(
    'owner details show full validity dates, refresh external changes, and update the dashboard on return',
    (tester) async {
      var paid = false;
      var detailReads = 0;
      var dashboardReads = 0;
      Map<String, Object?> current() => {
        ...booking(),
        'type': 'package',
        'booking_status': 'confirmed',
        'payment_status': paid ? 'paid' : 'unpaid',
        'access_status': paid ? 'available' : 'payment_required',
        'allowed_actions': <String>[],
        'valid_from': '2026-12-21T09:00:00+03:00',
        'valid_until': '2027-01-20T09:00:00+03:00',
      };
      final container = await mount(tester, (r) async {
        if (r.url.path.endsWith('/dashboard')) {
          dashboardReads++;
          return jsonResponse({...dashboard(), 'next_booking': current()});
        }
        if (r.url.path.endsWith('/bookings/7')) {
          detailReads++;
          return jsonResponse(current());
        }
        return base(r);
      });
      await tester.scrollUntilVisible(
        find.byType(BookingCard),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.byType(BookingCard));
      await tester.tap(find.byType(BookingCard));
      await tester.pumpAndSettle();
      expect(find.text('2026/12/21 09:00'), findsOneWidget);
      expect(find.text('2027/01/20 09:00'), findsOneWidget);
      paid = true;
      await tester.tap(find.byTooltip('Refresh booking'));
      await tester.pumpAndSettle();
      expect(detailReads, 2);
      expect(find.text('Confirmed · Paid'), findsOneWidget);
      container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(dashboardReads, 2);
      await tester.scrollUntilVisible(
        find.byType(BookingCard),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Confirmed · Paid'), findsOneWidget);
    },
  );

  for (final type in ['slot', 'package']) {
    testWidgets('$type records collection and then enables check-in', (
      tester,
    ) async {
      final writes = <Map<String, dynamic>>[];
      var paid = false;
      Map<String, Object?> current() => {
        ...booking(),
        'type': type,
        'booking_status': 'confirmed',
        'payment_status': paid ? 'paid' : 'unpaid',
        'access_status': paid ? 'available' : 'payment_required',
        'allowed_actions': [paid ? 'check_in' : 'collect_payment'],
        'outstanding_riyal': paid ? 0 : 120,
      };
      final container = await mount(tester, (r) async {
        if (r.url.path.endsWith('/bookings/7/collect-payment')) {
          writes.add(jsonDecode(r.body) as Map<String, dynamic>);
          paid = true;
          return jsonResponse(current());
        }
        if (r.url.path.endsWith('/bookings/7')) return jsonResponse(current());
        return base(r);
      });
      container.read(routerProvider).go('/bookings/7');
      await tester.pumpAndSettle();
      expect(find.text('Confirm check-in'), findsNothing);
      await tapText(tester, 'Record payment received');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(writes.single['amount_riyal'], 120);
      expect(writes.single['idempotency_key'], isNotEmpty);
      expect(find.text('Record payment received'), findsNothing);
      expect(find.text('Confirm check-in'), findsWidgets);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm check-in'));
      await tester.pumpAndSettle();
      container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
