import '../../l10n/localization.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../discovery/domain/venue.dart';
import '../discovery/domain/place_details.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import '../profile/profile_controller.dart';
import 'membership.dart';
import 'membership_screens.dart';
import 'online_payment.dart';
import 'membership_widgets.dart';

class MembershipCheckout {
  const MembershipCheckout(this.place, this.package);
  final Venue place;
  final PlacePackage package;
}

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, required this.selection});
  final MembershipCheckout selection;
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final notes = TextEditingController();
  late final keyValue = List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  String? selectedMethod;
  bool busy = false;
  String? error;
  Map<String, dynamic>? submittedBody;
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> submit(String method) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final selection = widget.selection;
    submittedBody ??= {
      if (method == 'online') 'expected_price_riyal': selection.package.price,
      'type': 'package',
      'package_id': int.parse(selection.package.id),
      'confirmation_method': method,
      'notes': notes.text.trim(),
      'idempotency_key': keyValue,
    };
    try {
      final data = await ref
          .read(profileApiProvider)
          .request('bookings', method: 'POST', body: submittedBody);
      ref.invalidate(profileProvider);
      if (!mounted) return;
      if (method == 'online') {
        final id = data['id'].toString();
        final paid = await payOnline(context, ref.read(profileApiProvider), id);
        if (!mounted) return;
        ref.invalidate(membershipProvider(id));
        ref.invalidate(profileProvider);
        if (paid) {
          context.replace('/memberships/$id');
        } else {
          setState(() => busy = false);
        }
        return;
      }
      final booking = Membership({
        ...data,
        'place': {
          'name': selection.place.name,
          'whatsapp': selection.place.whatsapp,
          'cover_image': {'url': selection.place.image},
        },
      });
      context.replace('/memberships/${booking.id}/submitted', extra: booking);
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
    final p = widget.selection.place, package = widget.selection.package;
    final locked = submittedBody != null;
    final payment = package.price > 0 ? ref.watch(onlinePaymentProvider) : null;
    final cardAvailable = payment?.value == true;
    final fallback = p.whatsapp.isEmpty ? 'pay_on_arrival' : 'whatsapp';
    final method =
        submittedBody?['confirmation_method'] as String? ??
        switch (selectedMethod) {
          null || 'online' => cardAvailable ? 'online' : fallback,
          final choice => choice,
        };
    final loading = payment?.isLoading == true && !locked;
    return MembershipPage(
      title: context.l10n.confirmMembership,
      subtitle: context.l10n.reviewThePackageAndHowToConfirm,
      footer: CheckoutFooter(
        price: package.priceLabel(context.l10n),
        loading: loading,
        busy: busy,
        online: method == 'online',
        onSubmit: () => submit(method),
      ),
      children: [
        MembershipSummary(
          name: p.name,
          detail: package.name,
          photo: p.image,
          footer: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              spacing: 6,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 17,
                  color: AppColors.brand,
                ),
                Expanded(
                  child: DetailText(
                    context.l10n.membershipDuration,
                    size: 14,
                    bold: true,
                  ),
                ),
                Flexible(
                  child: DetailText(
                    membershipDuration(package.days, context.l10n),
                    size: 15,
                    bold: true,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),
        ),
        DetailText(context.l10n.paymentMethod, size: 17, bold: true),
        if (loading)
          const CheckoutShimmer(count: 3)
        else ...[
          for (final option in [
            if (cardAvailable || method == 'online') 'online',
            'whatsapp',
            'pay_on_arrival',
          ])
            CheckoutOption(
              method: option,
              selected: method == option,
              whatsappAvailable: p.whatsapp.isNotEmpty,
              onTap: locked
                  ? null
                  : () => setState(() => selectedMethod = option),
            ),
        ],
        CheckoutNotes(controller: notes, enabled: !locked),
        if (!loading && method != 'online')
          MembershipNotice(
            context.l10n.yourRequestNeedsVenueConfirmation,
            context.l10n.submittingARequestDoesnTActivateMembership,
          ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              context.l10n.nyouCanSafelySubmitTheSameRequest(
                (error).toString(),
              ),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
