import 'package:qr_flutter/qr_flutter.dart';
import '../../l10n/localization.dart';
import 'dart:async';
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
import 'online_payment.dart';
import 'wallet_action.dart';
import 'membership_widgets.dart';

final membershipProvider = FutureProvider.autoDispose
    .family<Membership, String>((ref, id) async {
      ref.watch(authProvider.select((value) => value.value?.token));
      final booking = Membership(
        await ref.read(profileApiProvider).request('bookings/$id'),
      );
      final expiry = booking.end;
      if (expiry != null && expiry.isAfter(DateTime.now())) {
        final timer = Timer(
          expiry.difference(DateTime.now()),
          ref.invalidateSelf,
        );
        ref.onDispose(timer.cancel);
      }
      return booking;
    }, retry: (_, _) => null);
final accessProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
      ref.watch(authProvider.select((value) => value.value?.token));
      return ref.read(profileApiProvider).request('bookings/$id/access');
    }, retry: (_, _) => null);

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
  final rows = <Membership>[];
  int? next = 1;
  int generation = 0;
  String filter = 'all';
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 300) load();
    });
    Future.microtask(load);
  }

  Future<void> load() async {
    if (busy || next == null) return;
    final run = generation, page = next!, selected = filter;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await ref
          .read(profileApiProvider)
          .request('bookings?page=$page&per_page=10&status=$selected');
      if (!mounted || run != generation) return;
      setState(() {
        rows.addAll(
          (data['data'] as List).map(
            (row) => Membership(row as Map<String, dynamic>),
          ),
        );
        next = page < (data['last_page'] as int) ? page + 1 : null;
        busy = false;
      });
    } catch (e) {
      if (mounted && run == generation) {
        setState(() {
          busy = false;
          error = '$e';
        });
      }
    }
  }

  Future<void> refresh([String? status]) async {
    generation++;
    setState(() {
      filter = status ?? filter;
      rows.clear();
      next = 1;
      busy = false;
      error = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    await load();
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
        generation++;
        if (mounted) context.go('/profile');
      }
    });
    if (ref.watch(authProvider).value == null) return const ProfileScreen();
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
                      child: _MembershipCard(booking: booking),
                    ),
                  if (busy)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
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

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push('/memberships/${booking.id}'),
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
                  end: 16,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: booking.active ? AppColors.lime : AppColors.soft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DetailText(
                      booking.status(context.l10n),
                      size: 11,
                      bold: true,
                      color: AppColors.brand,
                    ),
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
      loading: () => const DiscoveryShell(
        navigation: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => MembershipPage(
        title: access ? context.l10n.entryPass : context.l10n.requestDetails,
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
    final now = DateTime.now();
    final hold = DateTime.tryParse("${b.slot['hold_expires_at']}");
    final canSwitch =
        b.pending &&
        !b.online &&
        !b.expired &&
        (b.json['total_riyal'] as int? ?? 0) > 0 &&
        (!b.isSlot ||
            (hold != null &&
                hold.isAfter(now) &&
                b.start?.isAfter(now.add(const Duration(minutes: 15))) ==
                    true)) &&
        ref.watch(onlinePaymentProvider).value == true;
    return MembershipPage(
      onRefresh: () async {
        ref.invalidate(membershipProvider(b.id));
        await ref.read(membershipProvider(b.id).future);
      },
      title: b.isSlot
          ? context.l10n.bookingDetails
          : b.expired || b.active
          ? context.l10n.membershipDetails
          : context.l10n.requestDetails,
      subtitle: b.isSlot
          ? context.l10n.allYourBookingDetailsInOnePlace
          : b.expired
          ? context.l10n.previousMembership
          : context.l10n.trackTheNextStepForYourMembership,
      children: [
        MembershipBox(
          soft: true,
          padding: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 46,
                    height: 46,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const MembershipIcon('fbcce', size: 46),
                        MembershipIcon(
                          b.active ||
                                  (b.isSlot && b.json['status'] == 'confirmed')
                              ? 'fbc8f'
                              : b.pending || b.expired
                              ? '8357d'
                              : 'da305',
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        DetailText(
                          b.isSlot
                              ? context.l10n.booking((b.reference).toString())
                              : b.expired
                              ? context.l10n.previousMembership
                              : context.l10n.request((b.reference).toString()),
                          size: 12,
                          bold: true,
                          color: AppColors.brand,
                        ),
                        DetailText(
                          b.isSlot
                              ? b.status(context.l10n)
                              : b.active
                              ? context.l10n.yourMembershipIsActive
                              : b.pending
                              ? b.online
                                    ? context.l10n.paymentPending
                                    : context.l10n.awaitingVenueConfirmation
                              : b.expired
                              ? context.l10n.yourMembershipHasExpired
                              : context.l10n.theRequestWasnTActivated,
                          size: 21,
                          bold: true,
                          color: AppColors.brand,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              DetailText(
                b.isSlot
                    ? b.dates(context.l10n)
                    : b.pending
                    ? b.online
                          ? context.l10n.onlineConfirmation
                          : context.l10n.yourRequestHasBeenSentMembershipStarts
                    : b.expired
                    ? context.l10n.yourMembershipHasExpiredAndTheEntry
                    : b.active
                    ? b.dates(context.l10n)
                    : context.l10n.checkWithTheVenueBeforeSubmittingA,
                size: 12,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
        MembershipSummary(
          name: b.name(context.l10n),
          detail: b.packageName(context.l10n),
          meta: '${b.price(context.l10n)} · ${b.method(context.l10n)}',
          photo: b.photo,
        ),
        if (canSwitch) _ResumePayment(b.id, switchMethod: true),
        if (b.online &&
            b.pending &&
            !b.expired &&
            (b.json['total_riyal'] as int? ?? 0) > 0)
          _ResumePayment(b.id)
        else if (b.online && b.isSlot && b.json['status'] == 'confirmed')
          MembershipNotice(
            context.l10n.yourBookingIsConfirmed,
            context.l10n.paymentReceived,
          )
        else if (b.isSlot)
          MembershipNotice(
            b.json['status'] == 'confirmed'
                ? context.l10n.yourBookingIsConfirmed
                : b.pending
                ? context.l10n.awaitingVenueConfirmation
                : context.l10n.bookingStatus(
                    (b.status(context.l10n)).toString(),
                  ),
            b.json['status'] == 'confirmed'
                ? context.l10n.payOnArrivalAtTheVenueKeep
                : b.pending
                ? context.l10n.waitForVenueConfirmationBeforeVisitingAnd
                : context.l10n.checkYourBookingStatusBeforeVisitingThe,
          )
        else if (b.pending) ...[
          _Timeline(
            context.l10n.requestSent,
            membershipDate(
              DateTime.tryParse('${b.json['created_at']}'),
              context.l10n,
            ),
            'fbc8f',
          ),
          _Timeline(
            context.l10n.awaitingVenueConfirmation,
            context.l10n.theVenueMayContactYouToComplete,
            '4d96a',
          ),
          _Timeline(
            context.l10n.membershipActivation,
            context.l10n.datesAndEntryCodeAppearAfterActivation,
            'eecd4',
          ),
          MembershipNotice(
            context.l10n.beforeVisitingTheClub,
            context.l10n.waitForConfirmationEntryCodesAreUnavailable,
          ),
        ] else if (b.expired)
          MembershipNotice(
            context.l10n.readyToGetBackToTraining,
            context.l10n.checkCurrentPricesAndPackagesBeforeRequesting,
          )
        else if (!b.active && !b.isSlot)
          MembershipNotice(
            context.l10n.whatSNext,
            context.l10n.contactTheVenueToUnderstandWhyYour,
            soft: false,
          ),
        if (b.isSlot && b.json['status'] == 'confirmed' && !b.expired) ...[
          _BookingQr(bookingId: b.id),
          WalletAction(bookingId: b.id),
        ],
        if (b.active)
          MembershipAction(
            context.l10n.viewEntryPass,
            onTap: () => context.push('/memberships/${b.id}/access'),
          ),
        MembershipAction(
          b.expired
              ? context.l10n.browseCurrentPackages
              : !b.pending && !b.active && !b.isSlot
              ? context.l10n.chooseAnotherPackage
              : context.l10n.viewVenueDetails,
          onTap: () => context.push(
            '/places/${b.placeId}${b.expired || (!b.pending && !b.active && !b.isSlot) ? '/packages' : ''}',
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline(this.title, this.detail, this.icon);
  final String title, detail, icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        MembershipIcon(icon, size: 20),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 5,
            children: [
              DetailText(title, size: 14, bold: true),
              DetailText(detail, size: 11, color: AppColors.muted),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Access extends ConsumerWidget {
  const _Access({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    if (!b.active) {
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
                    context.l10n.active,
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
            loading: () => const Center(child: CircularProgressIndicator()),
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
  const _BookingQr({required this.bookingId});
  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => MembershipBox(
    padding: 24,
    child: ref
        .watch(accessProvider(bookingId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Column(
            children: [
              Text(context.l10n.unableToDisplayEntryCode),
              TextButton(
                onPressed: () => ref.invalidate(accessProvider(bookingId)),
                child: Text(context.l10n.tryAgain),
              ),
            ],
          ),
          data: (data) => Column(
            children: [
              DetailText(context.l10n.entryCode, color: AppColors.muted),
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
            await payOnline(context, ref.read(profileApiProvider), widget.id);
            if (!mounted) return;
            setState(() => busy = false);
            ref.invalidate(profileProvider);
            ref.invalidate(membershipProvider(widget.id));
          },
  );
}
