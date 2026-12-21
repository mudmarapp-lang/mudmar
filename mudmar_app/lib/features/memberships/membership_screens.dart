import 'package:qr_flutter/qr_flutter.dart';
import '../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/design/app_theme.dart';
import '../auth/auth_controller.dart';
import '../profile/profile_controller.dart';
import '../profile/profile_screens.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import 'membership.dart';
import '../discovery/domain/venue.dart' show formatNumber;
import 'booking_controller.dart';
import 'online_payment.dart';
import 'wallet_action.dart';
import 'membership_widgets.dart';

export 'booking_controller.dart' show membershipProvider, accessProvider;

Future<void> openMembershipLink(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.unableToOpenTheLinkPleaseTry)),
    );
  }
}

Widget contactMembership(BuildContext context, Membership booking) {
  final phone = (booking.place['whatsapp'] as String? ?? '').replaceAll(
    RegExp(r'\D'),
    '',
  );
  return TextButton(
    onPressed: phone.isEmpty
        ? null
        : () => openMembershipLink(
            context,
            Uri.https('wa.me', '/$phone', {
              'text': context.l10n.helloIDLikeToFollowUp(
                (booking.reference).toString(),
              ),
            }),
          ),
    child: Text(
      phone.isEmpty
          ? context.l10n.whatsappIsUnavailableForThisVenue
          : context.l10n.contactTheVenueOnWhatsapp,
    ),
  );
}

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});
  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  final scroll = ScrollController();
  final bookingsId = Object();
  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 300) load();
    });
    Future.microtask(() {
      if (mounted) load();
    });
  }

  Future<void> load() => ref.read(bookingsProvider(bookingsId).notifier).load();

  Future<void> refresh([String? status]) async {
    final refreshing = ref
        .read(bookingsProvider(bookingsId).notifier)
        .refresh(status);
    if (scroll.hasClients) scroll.jumpTo(0);
    await refreshing;
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider.select((auth) => auth.value?.token), (
      previous,
      current,
    ) {
      if (previous != null && previous != current) {
        if (mounted) context.go('/profile');
      }
    });
    final state = ref.watch(bookingsProvider(bookingsId));
    if (ref.watch(authProvider).value == null) return const ProfileScreen();
    final rows = state.items, next = state.nextPage, filter = state.filter;
    final busy = state.busy, error = state.error;
    final empty = rows.isEmpty && !busy && error == null && filter == 'all';
    return DiscoveryShell(
      child: Column(
        children: [
          PageHeading(
            context.l10n.myBookings,
            subtitle: empty
                ? context.l10n.yourFitnessJourneyDeservesTheRightStart
                : context.l10n.yourFitnessJourneyInOnePlace,
            bottomPadding: 14,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  if (!empty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final tab in {
                            'all': context.l10n.all,
                            'active': context.l10n.active,
                            'pending': context.l10n.awaitingConfirmation,
                            'expired': context.l10n.expired,
                          }.entries)
                            Expanded(
                              child: Semantics(
                                selected: filter == tab.key,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    backgroundColor: filter == tab.key
                                        ? AppColors.brand
                                        : Colors.white,
                                    foregroundColor: filter == tab.key
                                        ? Colors.white
                                        : AppColors.brand,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    textStyle: const TextStyle(
                                      fontFamily: 'ThmanyahSans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: () => refresh(tab.key),
                                  child: Text(
                                    tab.value,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  for (final booking in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _MembershipCard(
                        booking: booking,
                        onTap: () async {
                          await context.push('/memberships/${booking.id}');
                          if (mounted) await refresh();
                        },
                      ),
                    ),
                  if (busy) BookingsShimmer(count: rows.isEmpty ? 3 : 1),
                  if (error != null)
                    TextButton(
                      onPressed: load,
                      child: Text(context.l10n.tryAgain2((error).toString())),
                    ),
                  if (empty) ...[
                    const SizedBox(height: 50),
                    MembershipBox(
                      soft: true,
                      padding: 28,
                      child: Column(
                        children: [
                          SizedBox(
                            width: 88,
                            height: 88,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const MembershipIcon('1f1ae', size: 88),
                                const MembershipIcon('2bbe9', size: 44),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          DetailText(
                            context.l10n.yourFirstMembershipAwaits,
                            size: 24,
                            bold: true,
                            align: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          DetailText(
                            context.l10n.chooseTheRightPlaceAndPackageNyour,
                            size: 14,
                            color: AppColors.muted,
                            align: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    MembershipAction(
                      context.l10n.discoverPlaces,
                      onTap: () => context.go('/'),
                    ),
                  ],
                  if (!busy && error == null && rows.isEmpty && !empty)
                    MembershipNotice(
                      context.l10n.noMembershipsWithThisStatus,
                      context.l10n.chooseAnotherStatusToViewYourRequests,
                    ),
                  if (!busy && error == null && next != null && rows.isNotEmpty)
                    TextButton(
                      onPressed: load,
                      child: Text(context.l10n.loadMore),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingBadge extends StatelessWidget {
  const _BookingBadge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: foreground,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.booking, required this.onTap});
  final Membership booking;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 98,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MembershipPhoto(booking.photo),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x1A050D0A), Color(0xE6050D0A)],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 16,
                  end: 16,
                  top: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _BookingBadge(
                        label: booking.isSlot
                            ? context.l10n.timedBooking2
                            : context.l10n.membershipBadge,
                        background: AppColors.brand,
                        foreground: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: _BookingBadge(
                          label: booking.status(context.l10n),
                          background: booking.active
                              ? AppColors.lime
                              : AppColors.soft,
                          foreground: AppColors.brand,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  start: 16,
                  end: 16,
                  bottom: 12,
                  child: DetailText(
                    booking.name(context.l10n),
                    size: 18,
                    bold: true,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                DetailText(
                  booking.packageName(context.l10n),
                  size: 13,
                  bold: true,
                ),
                DetailText(
                  booking.dates(context.l10n),
                  size: 11,
                  color: AppColors.muted,
                ),
                Row(
                  children: [
                    Expanded(
                      child: DetailText(
                        booking.price(context.l10n),
                        size: 18,
                        bold: true,
                        color: AppColors.brand,
                      ),
                    ),
                    DetailText(
                      booking.isSlot
                          ? context.l10n.viewBookingDetails
                          : booking.active
                          ? context.l10n.viewEntryPass
                          : booking.expired
                          ? context.l10n.browsePackages
                          : context.l10n.trackRequest,
                      size: 12,
                      bold: true,
                      color: AppColors.brand,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class MembershipScreen extends ConsumerWidget {
  const MembershipScreen({
    super.key,
    required this.id,
    this.submitted,
    this.access = false,
  });
  final String id;
  final Membership? submitted;
  final bool access;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (submitted != null) return _Submitted(booking: submitted!);
    final state = ref.watch(membershipProvider(id));
    return state.when(
      loading: () => MembershipPage(
        title: access ? context.l10n.entryPass : context.l10n.bookingDetails,
        subtitle: access
            ? context.l10n.showYourCodeWhenYouArriveAt
            : context.l10n.allYourBookingDetailsInOnePlace,
        children: [
          if (access)
            const BookingPassShimmer()
          else
            const BookingDetailsShimmer(),
        ],
      ),
      error: (e, _) => MembershipPage(
        title: access ? context.l10n.entryPass : context.l10n.bookingDetails,
        subtitle: context.l10n.unableToLoadData,
        children: [
          Text('$e'),
          MembershipAction(
            context.l10n.tryAgain,
            onTap: () {
              ref.invalidate(membershipProvider(id));
              ref.invalidate(accessProvider(id));
            },
          ),
        ],
      ),
      data: (booking) =>
          access ? _Access(booking: booking) : _Details(booking: booking),
    );
  }
}

class _Submitted extends StatelessWidget {
  const _Submitted({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context) => MembershipPage(
    title: context.l10n.yourRequestHasBeenSent,
    subtitle: context.l10n.yourFirstStepHasReachedTheClub,
    children: [
      MembershipBox(
        soft: true,
        padding: 18,
        child: Column(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const MembershipIcon('21d7a', size: 56),
                  const MembershipIcon('fbc8f', size: 24),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DetailText(
              context.l10n.awaitingVenueConfirmation,
              size: 23,
              bold: true,
              color: AppColors.brand,
              align: TextAlign.center,
            ),
            const SizedBox(height: 7),
            DetailText(
              context.l10n.yourRequestHasBeenSentYourMembership,
              size: 12,
              color: AppColors.muted,
              align: TextAlign.center,
            ),
          ],
        ),
      ),
      MembershipSummary(
        name: booking.name(context.l10n),
        detail: booking.packageName(context.l10n),
        meta: booking.duration(context.l10n),
        photo: booking.photo,
      ),
      MembershipBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              children: [
                Expanded(
                  child: DetailText(
                    context.l10n.requestNumber,
                    size: 13,
                    color: AppColors.muted,
                  ),
                ),
                Flexible(
                  child: Text(
                    booking.reference,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
              ],
            ),
            DetailText(
              context.l10n.confirmationMethod(
                (booking.method(context.l10n)).toString(),
              ),
              size: 13,
              bold: true,
            ),
            DetailText(
              booking.json['confirmation_method'] == 'whatsapp'
                  ? context.l10n.completeConfirmationWithTheVenueThenTrack
                  : context.l10n.waitForVenueConfirmationBeforeVisitingAnd,
              size: 13,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
      MembershipAction(
        context.l10n.trackRequestStatus,
        onTap: () => context.replace('/memberships/${booking.id}'),
      ),
      if (booking.json['confirmation_method'] == 'whatsapp')
        contactMembership(context, booking)
      else
        DetailText(
          context.l10n.membershipStartsAfterVenueConfirmation,
          size: 13,
          color: AppColors.muted,
          align: TextAlign.center,
        ),
    ],
  );
}

class _Details extends ConsumerWidget {
  const _Details({required this.booking});
  final Membership booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final l = context.l10n;
    final canSwitch =
        b.canPay && !b.online && ref.watch(onlinePaymentProvider).value == true;
    final canEnter = b.canShowQr;
    final guidance =
        b.accessGuidance(l) ??
        (b.pending && !b.expired
            ? b.online
                  ? l.onlineConfirmation
                  : b.isSlot
                  ? l.waitForVenueConfirmationBeforeVisitingAnd
                  : l.yourRequestHasBeenSentMembershipStarts
            : b.isSlot
            ? canEnter
                  ? b.online
                        ? l.paymentReceived
                        : l.payOnArrivalAtTheVenueKeep
                  : l.checkYourBookingStatusBeforeVisitingThe
            : b.expired
            ? l.yourMembershipHasExpiredAndTheEntry
            : b.active
            ? l.showThisCodeAtReception
            : l.contactTheVenueToUnderstandWhyYour);
    final address = (b.place['address'] as String? ?? '').trim();
    final notes = (b.json['notes'] as String? ?? '').trim();
    return MembershipPage(
      onRefresh: () async {
        ref.invalidate(membershipProvider(b.id));
        ref.invalidate(accessProvider(b.id));
        ref.invalidate(walletAvailabilityProvider(b.id));
        await ref.read(membershipProvider(b.id).future);
      },
      title: l.bookingDetails,
      subtitle: l.allYourBookingDetailsInOnePlace,
      children: [
        BookingStatusCard(
          type: b.isSlot ? l.timedBooking2 : l.membershipBadge,
          status: b.status(l),
          reference: b.reference,
          detail: guidance,
          ready: b.hasLifecycle ? b.accessState == 'available' : canEnter,
          pending: b.pending && !b.expired,
        ),
        MembershipSummary(
          name: b.name(l),
          detail: b.packageName(l),
          meta: address.isEmpty ? null : address,
          photo: b.photo,
        ),
        if (canSwitch) _ResumePayment(b.id, switchMethod: true),
        if (b.canCheckPayment || (b.online && b.canPay)) _ResumePayment(b.id),
        BookingDetailSection(
          title: b.isSlot ? l.bookingTime : l.membershipValidity,
          icon: Icons.calendar_month_outlined,
          children: [
            if (b.isSlot) ...[
              BookingDetailRow(
                label: l.bookingDate,
                value: membershipDate(b.start, l),
              ),
              BookingDetailRow(
                label: l.bookingTime,
                value:
                    '${membershipTime(b.start, l)} — ${membershipTime(b.end, l)}',
              ),
            ] else ...[
              BookingDetailRow(label: l.package, value: b.packageName(l)),
              BookingDetailRow(label: l.validityDuration, value: b.duration(l)),
              if (b.start != null || b.end != null) ...[
                BookingDetailRow(
                  label: l.startDate,
                  value: membershipDate(b.start, l),
                ),
                BookingDetailRow(
                  label: l.endDate,
                  value: membershipDate(b.end, l),
                ),
              ] else
                DetailText(
                  l.datesAndEntryCodeAppearAfterActivation,
                  size: 12,
                  color: AppColors.muted,
                ),
              if (b.entitlement['remaining_sessions'] != null)
                BookingDetailRow(
                  label: l.sessionsRemaining,
                  value: formatNumber(
                    b.entitlement['remaining_sessions'] as int,
                    l.localeName,
                  ),
                ),
            ],
          ],
        ),
        BookingDetailSection(
          title: l.paymentDetails,
          icon: Icons.receipt_long_outlined,
          children: [
            BookingDetailRow(label: l.paymentMethod, value: b.method(l)),
            if (b.hasLifecycle)
              BookingDetailRow(
                label: l.paymentDetails,
                value: b.paymentLabel(l),
              ),
            const Divider(height: 1, color: AppColors.line),
            BookingDetailRow(
              label: l.total,
              value: b.price(l),
              emphasized: true,
            ),
          ],
        ),
        if (canEnter) ...[
          _BookingQr(booking: b),
          WalletAction(bookingId: b.id),
        ],
        if (b.pending && b.pendingDeadline != null)
          BookingDetailSection(
            title: l.bookingPendingDeadline,
            icon: Icons.timer_outlined,
            children: [
              Text(
                '${membershipDate(b.pendingDeadline, l)} · ${membershipTime(b.pendingDeadline, l)}',
              ),
            ],
          ),
        if (b.allows('cancel')) _CancelBooking(b.id),
        if (notes.isNotEmpty)
          BookingDetailSection(
            title: l.bookingNotes,
            icon: Icons.notes_rounded,
            children: [DetailText(notes, size: 14)],
          ),
        if (!b.isSlot && b.expired)
          MembershipAction(
            l.browseCurrentPackages,
            onTap: () => context.push('/places/${b.placeId}/packages'),
          ),
        BookingDetailSection(
          title: l.venue,
          icon: Icons.location_on_outlined,
          children: [
            if (address.isNotEmpty)
              DetailText(address, size: 13, color: AppColors.muted),
            MembershipAction(
              l.directionsToTheVenue,
              onTap: () => openMembershipLink(
                context,
                Uri.https('www.google.com', '/maps/dir/', {
                  'api': '1',
                  'destination':
                      b.place['latitude'] != null &&
                          b.place['longitude'] != null
                      ? '${b.place['latitude']},${b.place['longitude']}'
                      : '${b.name(l)} $address',
                }),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.push('/places/${b.placeId}'),
                child: Text(l.viewVenueDetails),
              ),
            ),
            contactMembership(context, b),
          ],
        ),
      ],
    );
  }
}

class _Access extends ConsumerWidget {
  const _Access({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    if (!b.canShowQr) {
      return MembershipPage(
        title: context.l10n.entryPass,
        subtitle: context.l10n.membershipInactive,
        children: [
          MembershipNotice(
            context.l10n.entryCodeUnavailable,
            context.l10n.makeSureYourMembershipIsActiveAnd,
          ),
          MembershipAction(
            context.l10n.refreshStatus,
            onTap: () {
              ref.invalidate(membershipProvider(b.id));
              ref.invalidate(accessProvider(b.id));
            },
          ),
        ],
      );
    }
    final pass = ref.watch(accessProvider(b.id));
    return MembershipPage(
      title: context.l10n.entryPass,
      subtitle: context.l10n.showYourCodeWhenYouArriveAt,
      children: [
        if (b.accessGuidance(context.l10n) != null)
          Text(b.accessGuidance(context.l10n)!, textAlign: TextAlign.center),
        MembershipBox(
          color: AppColors.brand,
          padding: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DetailText(
                      context.l10n.mudmar,
                      size: 18,
                      bold: true,
                      color: Colors.white,
                    ),
                  ),
                  DetailText(
                    b.status(context.l10n),
                    size: 12,
                    bold: true,
                    color: AppColors.lime,
                  ),
                ],
              ),
              DetailText(
                b.name(context.l10n),
                size: 23,
                bold: true,
                color: Colors.white,
              ),
              DetailText(b.packageName(context.l10n), color: Colors.white),
              DetailText(
                context.l10n.validUntil(
                  (membershipDate(b.end, context.l10n)).toString(),
                ),
                size: 12,
                color: Colors.white,
              ),
            ],
          ),
        ),
        MembershipBox(
          padding: 24,
          child: pass.when(
            loading: () => const BookingPassShimmer(),
            error: (_, _) => Column(
              children: [
                Text(context.l10n.unableToDisplayEntryCode),
                TextButton(
                  onPressed: () => ref.invalidate(accessProvider(b.id)),
                  child: Text(context.l10n.tryAgain),
                ),
              ],
            ),
            data: (data) => Column(
              spacing: 8,
              children: [
                DetailText(context.l10n.entryCode, color: AppColors.muted),
                QrImageView(
                  data: '${data['code']}',
                  size: 200,
                  padding: const EdgeInsets.all(24),
                  backgroundColor: Colors.white,
                  semanticsLabel: context.l10n.entryCode,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SelectableText(
                    '${data['code']}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
                DetailText(
                  context.l10n.showThisCodeAtReception,
                  size: 12,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
        WalletAction(bookingId: b.id),
        Row(
          spacing: 10,
          children: [
            for (final field in [
              (context.l10n.startDate, b.start, 'b0eab'),
              (context.l10n.endDate, b.end, '70fb2'),
            ])
              Expanded(
                child: MembershipBox(
                  padding: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Row(
                        children: [
                          MembershipIcon(field.$3),
                          const SizedBox(width: 6),
                          Flexible(
                            child: DetailText(
                              field.$1,
                              size: 15,
                              bold: true,
                              color: AppColors.brand,
                            ),
                          ),
                        ],
                      ),
                      DetailText(
                        membershipDate(field.$2, context.l10n),
                        size: 11,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        MembershipAction(
          context.l10n.directionsToTheVenue,
          onTap: () => openMembershipLink(
            context,
            Uri.https('www.google.com', '/maps/dir/', {
              'api': '1',
              'destination':
                  b.place['latitude'] != null && b.place['longitude'] != null
                  ? '${b.place['latitude']},${b.place['longitude']}'
                  : '${b.name(context.l10n)} ${b.place['address'] ?? ''}',
            }),
          ),
        ),
        contactMembership(context, b),
      ],
    );
  }
}

class _BookingQr extends ConsumerWidget {
  const _BookingQr({required this.booking});
  final Membership booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) => MembershipBox(
    padding: 24,
    child: ref
        .watch(accessProvider(booking.id))
        .when(
          loading: () => const BookingPassShimmer(),
          error: (_, _) => Column(
            children: [
              Text(context.l10n.unableToDisplayEntryCode),
              TextButton(
                onPressed: () => ref.invalidate(accessProvider(booking.id)),
                child: Text(context.l10n.tryAgain),
              ),
            ],
          ),
          data: (data) => Column(
            children: [
              DetailText(context.l10n.entryCode, color: AppColors.muted),
              if ((booking.accessState ?? data['access_status']) ==
                  'payment_required')
                Text(
                  context.l10n.accessPaymentRequired,
                  textAlign: TextAlign.center,
                ),
              if ((booking.accessState ?? data['access_status']) == 'upcoming')
                Text(context.l10n.accessUpcoming, textAlign: TextAlign.center),
              if ((booking.accessState ?? data['access_status']) == 'used')
                Text(context.l10n.accessUsed, textAlign: TextAlign.center),
              QrImageView(
                data: '${data['code']}',
                size: 200,
                padding: const EdgeInsets.all(24),
                backgroundColor: Colors.white,
                semanticsLabel: context.l10n.entryCode,
              ),
              SelectableText(
                '${data['code']}',
                textDirection: TextDirection.ltr,
              ),
              DetailText(
                context.l10n.showThisCodeAtReception,
                size: 12,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
  );
}

class _CancelBooking extends ConsumerStatefulWidget {
  const _CancelBooking(this.id);
  final String id;
  @override
  ConsumerState<_CancelBooking> createState() => _CancelBookingState();
}

class _CancelBookingState extends ConsumerState<_CancelBooking> {
  bool busy = false;
  Future<void> cancel() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(dialog.l10n.cancelBookingQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(dialog.l10n.close),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(dialog.l10n.cancelBookingAction),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => busy = true);
    try {
      await ref.read(bookingRepositoryProvider).cancel(widget.id);
      if (mounted) {
        ref.invalidate(membershipProvider(widget.id));
        ref.invalidate(profileProvider);
        ref.invalidate(accessProvider(widget.id));
        ref.invalidate(walletAvailabilityProvider(widget.id));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.unableToCompleteTheRequest)),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: busy ? null : cancel,
    child: Text(context.l10n.cancelBookingAction),
  );
}

class _ResumePayment extends ConsumerStatefulWidget {
  const _ResumePayment(this.id, {this.switchMethod = false});
  final bool switchMethod;
  final String id;
  @override
  ConsumerState<_ResumePayment> createState() => _ResumePaymentState();
}

class _ResumePaymentState extends ConsumerState<_ResumePayment> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => MembershipAction(
    widget.switchMethod
        ? context.l10n.payToConfirm
        : context.l10n.resumePayment,
    onTap: busy
        ? null
        : () async {
            setState(() => busy = true);
            if (widget.switchMethod) {
              final proceed = await showDialog<bool>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: Text(dialog.l10n.payToConfirm),
                  content: Text(dialog.l10n.switchToOnlineMessage),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: Text(dialog.l10n.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: Text(dialog.l10n.payOnline),
                    ),
                  ],
                ),
              );
              if (!context.mounted) return;
              if (proceed != true) {
                setState(() => busy = false);
                return;
              }
            }
            await payOnline(
              context,
              ref.read(bookingRepositoryProvider),
              widget.id,
            );
            if (!mounted) return;
            setState(() => busy = false);
            ref.invalidate(profileProvider);
            ref.invalidate(membershipProvider(widget.id));
          },
  );
}
