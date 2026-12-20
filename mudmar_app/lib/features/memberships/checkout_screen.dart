import '../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import '../profile/profile_controller.dart';
import 'membership.dart';
import 'booking_controller.dart';
import 'checkout_controller.dart';
import 'checkout_selection.dart';

import 'online_payment.dart';
import 'membership_widgets.dart';

export 'checkout_selection.dart' show MembershipCheckout;

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, required this.selection});
  final MembershipCheckout selection;
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final notes = TextEditingController();
  final checkoutId = Object();
  String? selectedMethod;
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> submit(String method) => ref
      .read(checkoutProvider(checkoutId).notifier)
      .submitPackage(
        widget.selection,
        method,
        notes.text,
        onCreated: (booking) async {
          if (!mounted) return;
          if (method == 'online') {
            final id = booking.id;
            await payOnline(context, ref.read(bookingRepositoryProvider), id);
            if (!mounted) return;
            ref.invalidate(membershipProvider(id));
            ref.invalidate(profileProvider);
            context.replace('/memberships/$id');
            return;
          }
          final selection = widget.selection;
          final submitted = Membership({
            ...booking.json,
            'place': {
              'name': selection.place.name,
              'whatsapp': selection.place.whatsapp,
              'cover_image': {'url': selection.place.image},
            },
          });
          context.replace(
            '/memberships/${submitted.id}/submitted',
            extra: submitted,
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(checkoutProvider(checkoutId));
    final busy = state.busy, error = state.error;
    final submittedBody = state.submittedBody;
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
