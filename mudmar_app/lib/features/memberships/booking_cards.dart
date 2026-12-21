part of 'membership_screens.dart';

class _BookingFilters extends StatelessWidget {
  const _BookingFilters({
    required this.filter,
    required this.total,
    required this.change,
  });
  final String filter;
  final int? total;
  final ValueChanged<String> change;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = {
      'all': l.all,
      'active': l.active,
      'pending': l.pendingFilter,
      'expired': l.expired,
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final tab in labels.entries)
            Expanded(
              flex: tab.key == filter
                  ? 14
                  : tab.key == 'pending'
                  ? 12
                  : 10,
              child: Semantics(
                selected: tab.key == filter,
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 6,
                    ),
                    backgroundColor: tab.key == filter
                        ? AppColors.brand
                        : Colors.transparent,
                    foregroundColor: tab.key == filter
                        ? Colors.white
                        : AppColors.ink,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => change(tab.key),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 5,
                    children: [
                      Text(
                        tab.value,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (tab.key == filter && total != null)
                        Text(
                          formatNumber(total!, l.localeName),
                          style: const TextStyle(
                            color: AppColors.lime,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BookingStatus extends StatelessWidget {
  const _BookingStatus(this.booking);
  final Membership booking;
  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (booking.bookingState) {
      'cancelled' => (
        const Color(0xffffe8e9),
        const Color(0xff922f44),
        Icons.cancel_outlined,
      ),
      _ when booking.expired || booking.bookingState == 'completed' => (
        const Color(0xffeff1f0),
        const Color(0xff53605c),
        Icons.history_rounded,
      ),
      'pending' => (
        const Color(0xfffff1d7),
        const Color(0xff875100),
        Icons.schedule_rounded,
      ),
      _ => (
        const Color(0xffdef5e6),
        AppColors.brand,
        Icons.check_circle_outline_rounded,
      ),
    };
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 14, color: fg),
          Flexible(
            child: DetailText(
              booking.status(context.l10n),
              size: 11,
              bold: true,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentBadge extends StatelessWidget {
  const _PaymentBadge(this.booking);
  final Membership booking;

  static bool visibleFor(Membership booking) =>
      booking.bookingState == 'confirmed' &&
      !booking.expired &&
      const {
        'unpaid',
        'partial',
        'processing',
        'failed',
      }.contains(booking.paymentState);

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xff834700);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xfffff0cc),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            const Icon(Icons.credit_card_rounded, size: 15, color: ink),
            Flexible(
              child: DetailText(
                booking.paymentLabel(context.l10n),
                size: 11,
                bold: true,
                color: ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.booking, required this.open});
  final Membership booking;
  final ValueChanged<String> open;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final l = context.l10n;
    final details = '/memberships/${b.id}';
    final past =
        b.expired ||
        b.bookingState == 'completed' ||
        b.bookingState == 'cancelled';
    final (action, path) = past
        ? b.isSlot
              ? (l.bookAgainAction, '/places/${b.placeId}?mode=times')
              : (l.renewMembershipAction, '/places/${b.placeId}/packages')
        : b.canShowQr
        ? (l.viewEntryPass, '$details/access')
        : (b.pending ? l.trackRequest : l.viewBookingDetails, details);
    final remaining = b.entitlement['remaining_sessions'] as int?;
    final total = b.package['session_count_snapshot'] as int?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(21),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          onTap: () => open(details),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 74,
                        height: 84,
                        child: MembershipPhoto(b.photo),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            spacing: 4,
                            children: [
                              Flexible(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 4,
                                  children: [
                                    Icon(
                                      b.isSlot
                                          ? Icons.calendar_today_outlined
                                          : Icons.style_outlined,
                                      size: 14,
                                      color: AppColors.muted,
                                    ),
                                    Flexible(
                                      child: DetailText(
                                        b.isSlot
                                            ? l.timedBooking2
                                            : l.membershipBadge,
                                        size: 11,
                                        color: AppColors.muted,
                                        bold: true,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Flexible(flex: 2, child: _BookingStatus(b)),
                            ],
                          ),
                          DetailText(b.name(l), size: 15, bold: true),
                          DetailText(
                            b.packageName(l),
                            size: 12,
                            color: AppColors.muted,
                          ),
                          if (b.isSlot)
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                DetailText(
                                  membershipDate(b.start, l),
                                  size: 12,
                                  bold: true,
                                ),
                                _TimeRange(b),
                              ],
                            )
                          else if (b.start != null || b.end != null)
                            DetailText(b.dates(l), size: 12, bold: true)
                          else if (b.package['validity_days_snapshot'] != null)
                            DetailText(b.duration(l), size: 12, bold: true),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!b.isSlot && remaining != null && b.active) ...[
                  const SizedBox(height: 8),
                  DetailText(
                    '${l.sessionsRemaining}  ${formatNumber(remaining, l.localeName)}${total != null && total > 0 ? " / ${formatNumber(total, l.localeName)}" : ""}',
                    size: 12,
                    bold: true,
                  ),
                  if (total != null && total > 0)
                    LinearProgressIndicator(
                      value: (remaining / total).clamp(0, 1),
                      backgroundColor: AppColors.soft,
                      borderRadius: BorderRadius.circular(5),
                    ),
                ],
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.line),
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  overflowAlignment: OverflowBarAlignment.end,
                  spacing: 6,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        DetailText(b.price(l), size: 16, bold: true),
                        if (_PaymentBadge.visibleFor(b)) _PaymentBadge(b),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (b.isSlot && b.bookingState == 'confirmed' && !past)
                          IconButton(
                            tooltip: l.directions,
                            icon: const Icon(Icons.directions_outlined),
                            onPressed: () => openMembershipLink(
                              context,
                              _directions(context, b),
                            ),
                          ),
                        Flexible(
                          child: TextButton.icon(
                            onPressed: () => open(path),
                            style: TextButton.styleFrom(
                              backgroundColor: past
                                  ? AppColors.soft
                                  : AppColors.brand,
                              foregroundColor: past
                                  ? AppColors.brand
                                  : Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 32),
                            ),
                            icon: Icon(
                              past
                                  ? Icons.refresh_rounded
                                  : b.canShowQr
                                  ? Icons.qr_code_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 16,
                            ),
                            label: Text(
                              action,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NextReservation extends StatelessWidget {
  const _NextReservation({required this.booking, required this.open});
  final Membership booking;
  final ValueChanged<String> open;
  @override
  Widget build(BuildContext context) {
    final b = booking;
    final l = context.l10n;
    final details = '/memberships/${b.id}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(details),
          child: Stack(
            children: [
              for (final size in [150.0, 185.0, 220.0])
                PositionedDirectional(
                  end: -size / 2,
                  top: 40 - size / 2,
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x22d6f279)),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DetailText(
                            l.nextReservation,
                            color: AppColors.lime,
                            bold: true,
                          ),
                        ),
                        Flexible(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: DetailText(
                              membershipDate(b.start, l),
                              size: 13,
                              color: AppColors.lime,
                              bold: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    DetailText(
                      b.name(l),
                      size: 19,
                      bold: true,
                      color: Colors.white,
                    ),
                    DetailText(b.packageName(l), size: 13, color: Colors.white),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _TimeRange(b, featured: true),
                          if (_PaymentBadge.visibleFor(b)) _PaymentBadge(b),
                        ],
                      ),
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          flex: 3,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              backgroundColor: AppColors.lime,
                              foregroundColor: AppColors.ink,
                            ),
                            onPressed: () =>
                                open(b.canShowQr ? '$details/access' : details),
                            icon: Icon(
                              b.canShowQr
                                  ? Icons.qr_code_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 19,
                            ),
                            label: Text(
                              b.canShowQr
                                  ? l.viewEntryPass
                                  : l.viewBookingDetails,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              minimumSize: const Size(0, 46),
                              foregroundColor: Colors.white,
                              backgroundColor: const Color(0x18ffffff),
                            ),
                            onPressed: () => openMembershipLink(
                              context,
                              _directions(context, b),
                            ),
                            icon: const Icon(
                              Icons.directions_outlined,
                              size: 19,
                            ),
                            label: Text(
                              l.directions,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Keep Arabic-Indic start and end times in chronological order.
class _TimeRange extends StatelessWidget {
  const _TimeRange(this.booking, {this.featured = false});
  final Membership booking;
  final bool featured;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    textDirection: TextDirection.ltr,
    children: [
      for (final value in [
        membershipTime(booking.start, context.l10n),
        ' – ',
        membershipTime(booking.end, context.l10n),
      ])
        DetailText(
          value,
          size: featured ? 26 : 12,
          bold: true,
          color: featured ? Colors.white : AppColors.brand,
        ),
    ],
  );
}
