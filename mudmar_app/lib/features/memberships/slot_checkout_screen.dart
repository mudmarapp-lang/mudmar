import '../../l10n/localization.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../discovery/domain/place_details.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import '../profile/profile_controller.dart';
import 'membership.dart';
import 'online_payment.dart';
import 'membership_screens.dart';
import 'membership_widgets.dart';

class SlotCheckout {
  const SlotCheckout(this.place, this.resource, this.slot);
  final Venue place;
  final PlaceResource resource;
  final PlaceSlot slot;
}

class SlotCheckoutScreen extends ConsumerStatefulWidget {
  const SlotCheckoutScreen({super.key, required this.selection});
  final SlotCheckout selection;
  @override
  ConsumerState<SlotCheckoutScreen> createState() => _SlotCheckoutScreenState();
}

class _SlotCheckoutScreenState extends ConsumerState<SlotCheckoutScreen> {
  final notes = TextEditingController();
  late final keyValue = List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  Map<String, dynamic>? body;
  bool cardSelected = true;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> submit(bool online) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final selection = widget.selection;
    body ??= {
      'type': 'slot',
      if (online) 'confirmation_method': 'online',
      'resource_id': int.parse(selection.resource.id),
      'starts_at': selection.slot.start.toUtc().toIso8601String(),
      'duration_minutes': selection.slot.end
          .difference(selection.slot.start)
          .inMinutes,
      'idempotency_key': keyValue,
      'notes': notes.text.trim(),
      'expected_price_riyal': selection.slot.price,
    };
    try {
      final booking = await ref
          .read(profileApiProvider)
          .request('bookings', method: 'POST', body: body);
      if (!mounted) return;
      final bookingId = '${booking['id']}';
      if (online) {
        final paid = await payOnline(
          context,
          ref.read(profileApiProvider),
          bookingId,
        );
        if (!mounted) return;
        if (!paid) {
          ref.invalidate(profileProvider);
          setState(() => busy = false);
          return;
        }
      }
      ref.invalidate(profileProvider);
      ref.invalidate(membershipProvider(bookingId));
      context.replace('/memberships/$bookingId');
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    final slot = selection.slot;
    final payment =
        slot.price > 0 &&
            slot.start.isAfter(DateTime.now().add(const Duration(minutes: 15)))
        ? ref.watch(onlinePaymentProvider)
        : null;
    final cardAvailable = payment?.value == true;
    final online = body == null
        ? cardAvailable && cardSelected
        : body!['confirmation_method'] == 'online';
    final loading = payment?.isLoading == true && body == null;
    final duration = slot.end.difference(slot.start).inMinutes;
    final price = context.l10n.sar2(
      (formatNumber(slot.price, context.l10n.localeName)).toString(),
    );
    return MembershipPage(
      title: context.l10n.confirmBooking,
      subtitle: context.l10n.checkTheVenueDateAndTimeBefore,
      footer: CheckoutFooter(
        price: price,
        loading: loading,
        busy: busy,
        online: online,
        onSubmit: () => submit(online),
      ),
      children: [
        MembershipSummary(
          name: selection.place.name,
          detail: selection.resource.name,
          meta: context.l10n.minutes(
            (formatNumber(duration, context.l10n.localeName)).toString(),
            duration,
          ),
          photo: selection.place.image,
          footer: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 17,
                        color: AppColors.brand,
                      ),
                      Flexible(
                        child: DetailText(
                          membershipDate(slot.start, context.l10n),
                          size: 14,
                          bold: true,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 18,
                        color: AppColors.brand,
                      ),
                      Flexible(
                        child: DetailText(
                          '${membershipTime(slot.start, context.l10n)} — ${membershipTime(slot.end, context.l10n)}',
                          size: 15,
                          bold: true,
                          color: AppColors.brand,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        DetailText(context.l10n.paymentMethod, size: 17, bold: true),
        if (loading)
          const CheckoutShimmer(count: 2)
        else ...[
          if (cardAvailable || online)
            CheckoutOption(
              method: 'online',
              selected: online,
              onTap: body == null
                  ? () => setState(() => cardSelected = true)
                  : null,
            ),
          CheckoutOption(
            method: 'pay_on_arrival',
            selected: !online,
            onTap: body == null
                ? () => setState(() => cardSelected = false)
                : null,
          ),
        ],
        CheckoutNotes(controller: notes, enabled: body == null),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (error != null)
          TextButton(
            onPressed: busy ? null : () => context.pop(),
            child: Text(context.l10n.goBackAndChooseAnotherTime),
          ),
      ],
    );
  }
}
