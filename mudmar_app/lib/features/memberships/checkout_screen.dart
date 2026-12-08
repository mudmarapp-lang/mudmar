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
  String method = 'whatsapp';
  bool busy = false;
  String? error;
  Map<String, dynamic>? submittedBody;
  @override
  void initState() {
    super.initState();
    if (widget.selection.place.whatsapp.isEmpty) method = 'pay_on_arrival';
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    final selection = widget.selection;
    submittedBody ??= {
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
    return MembershipPage(
      title: context.l10n.confirmMembership,
      subtitle: context.l10n.reviewThePackageAndHowToConfirm,
      footer: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DetailText(
                      context.l10n.total,
                      size: 11,
                      color: AppColors.muted,
                    ),
                    DetailText(
                      package.priceLabel(context.l10n),
                      size: 23,
                      bold: true,
                      color: AppColors.brand,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: MembershipAction(
                  busy ? context.l10n.sending : context.l10n.sendRequest,
                  onTap: busy ? null : submit,
                ),
              ),
            ],
          ),
        ),
      ),
      children: [
        MembershipSummary(
          name: p.name,
          detail: package.name,
          meta: membershipDuration(package.days, context.l10n),
          photo: p.image,
        ),
        MembershipBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(child: DetailText(package.name, bold: true)),
                  DetailText(
                    package.priceLabel(context.l10n),
                    size: 19,
                    bold: true,
                    color: AppColors.brand,
                  ),
                ],
              ),
              DetailText(
                context.l10n.membershipDuration2(
                  (membershipDuration(package.days, context.l10n)).toString(),
                ),
                size: 12,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
        DetailText(context.l10n.confirmationMethod2, size: 17, bold: true),
        for (final option in ['whatsapp', 'pay_on_arrival'])
          Padding(
            padding: const EdgeInsets.only(bottom: 0),
            child: Semantics(
              selected: method == option,
              button: true,
              child: Material(
                color: method == option ? AppColors.soft : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: method == option ? AppColors.brand : AppColors.line,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: locked || (option == 'whatsapp' && p.whatsapp.isEmpty)
                      ? null
                      : () => setState(() => method = option),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              DetailText(
                                option == 'whatsapp'
                                    ? context.l10n.viaWhatsapp
                                    : context.l10n.payOnArrival,
                                bold: true,
                                size: 15,
                              ),
                              DetailText(
                                option == 'whatsapp'
                                    ? p.whatsapp.isEmpty
                                          ? context
                                                .l10n
                                                .whatsappIsUnavailableForThisVenue
                                          : context
                                                .l10n
                                                .contactTheVenueToCompleteConfirmation
                                    : context
                                          .l10n
                                          .payAtTheVenueAfterYourRequest,
                                size: 11,
                                color: AppColors.muted,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Stack(
                            children: [
                              MembershipIcon(
                                method == option ? '2b136' : 'a628c',
                                size: 24,
                              ),
                              if (method == option)
                                const Center(
                                  child: MembershipIcon('c7403', size: 12),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        MembershipBox(
          padding: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DetailText(
                context.l10n.notesOptional,
                size: 12,
                color: AppColors.muted,
              ),
              Semantics(
                label: context.l10n.notesOptional,
                child: TextField(
                  controller: notes,
                  enabled: !locked,
                  maxLength: 2000,
                  minLines: 1,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 15),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintText: context.l10n.addAnyDetailsYouDLikeTo,
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
        ),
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
