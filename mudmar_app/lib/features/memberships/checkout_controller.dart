import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'booking_controller.dart';
import 'checkout_selection.dart';
import 'membership.dart';

class CheckoutState {
  const CheckoutState({this.submittedBody, this.busy = false, this.error});
  final Map<String, dynamic>? submittedBody;
  final bool busy;
  final String? error;
}

/// Each screen instance owns a checkout attempt, including its retry key.
final checkoutProvider = NotifierProvider.autoDispose
    .family<CheckoutController, CheckoutState, Object>(
      (_) => CheckoutController(),
    );

class CheckoutController extends Notifier<CheckoutState> {
  late final String _key = List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  @override
  CheckoutState build() => const CheckoutState();

  Future<void> submitPackage(
    MembershipCheckout selection,
    String method,
    String notes, {
    required Future<void> Function(Membership) onCreated,
  }) => _submit(
    () => {
      'expected_price_riyal': selection.package.price,
      'type': 'package',
      'package_id': int.parse(selection.package.id),
      'confirmation_method': method,
      'payment_method': method == 'online' ? 'online' : 'pay_on_arrival',
      if (method == 'whatsapp') 'contact_channel': 'whatsapp',
      'notes': notes.trim(),
      'idempotency_key': _key,
    },
    onCreated,
  );

  Future<void> submitSlot(
    SlotCheckout selection,
    bool online,
    String notes, {
    required Future<void> Function(Membership) onCreated,
  }) => _submit(
    () => {
      'type': 'slot',
      if (online) 'confirmation_method': 'online',
      'payment_method': online ? 'online' : 'pay_on_arrival',
      'resource_id': int.parse(selection.resource.id),
      'starts_at': selection.slot.start.toUtc().toIso8601String(),
      'duration_minutes': selection.slot.end
          .difference(selection.slot.start)
          .inMinutes,
      'idempotency_key': _key,
      'notes': notes.trim(),
      'expected_price_riyal': selection.slot.price,
    },
    onCreated,
  );

  Future<void> _submit(
    Map<String, dynamic> Function() body,
    Future<void> Function(Membership) onCreated,
  ) async {
    if (state.busy) return;
    state = CheckoutState(submittedBody: state.submittedBody, busy: true);
    try {
      final submitted =
          state.submittedBody ?? Map<String, dynamic>.unmodifiable(body());
      state = CheckoutState(submittedBody: submitted, busy: true);
      final booking = await ref
          .read(bookingRepositoryProvider)
          .create(submitted);
      if (!ref.mounted) return;
      // Navigation and the payment web view remain owned by the screen.
      await onCreated(booking);
    } catch (error) {
      if (!ref.mounted) return;
      state = CheckoutState(
        submittedBody: state.submittedBody,
        error: '$error',
      );
    }
  }
}
