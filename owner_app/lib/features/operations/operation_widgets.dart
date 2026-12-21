import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/feedback.dart';
import '../../l10n/localization.dart';
import 'operations_repository.dart';

DateTime riyadhNow() => DateTime.now().toUtc().add(const Duration(hours: 3));
String dateKey(DateTime date) => DateFormat('yyyy-MM-dd', 'en').format(date);
String number(BuildContext context, num value) => NumberFormat.decimalPattern(
  Localizations.localeOf(context).languageCode,
).format(value);
String money(BuildContext context, int value) =>
    '${number(context, value)} ${context.l10n.currencySar}';
String timeLabel(BuildContext context, DateTime? date) => date == null
    ? '—'
    : DateFormat(
        'HH:mm',
        Localizations.localeOf(context).languageCode,
      ).format(date.toUtc().add(const Duration(hours: 3)));
String dateTimeLabel(BuildContext context, DateTime? date) => date == null
    ? '—'
    : DateFormat(
        'yyyy/MM/dd HH:mm',
        Localizations.localeOf(context).languageCode,
      ).format(date.toUtc().add(const Duration(hours: 3)));
String bookingPaymentLabel(BuildContext context, OperationalBooking booking) =>
    booking.paymentNeedsReview
    ? context.l10n.bookingPaymentReview
    : paymentLabel(context, booking.paymentState);
String operationFailure(BuildContext context, Object? error) =>
    error is ApiFailure && error.statusCode == 409
    ? context.l10n.priceChanged
    : error is ApiFailure && error.statusCode == 410
    ? context.l10n.requestExpired
    : failureMessage(context, error);
String operationStatus(BuildContext context, String status) => switch (status) {
  'confirmed' => context.l10n.statusConfirmed,
  'completed' => context.l10n.statusCompleted,
  'cancelled' => context.l10n.statusCancelled,
  'expired' => context.l10n.statusExpired,
  _ => context.l10n.statusPending,
};
String paymentLabel(BuildContext context, String? value) => switch (value) {
  'processing' => context.l10n.bookingPaymentProcessing,
  'paid' => context.l10n.paidLabel,
  'partial' => context.l10n.partialPaidLabel,
  'unpaid' || 'pending' => context.l10n.unpaidLabel,
  'refunded' => context.l10n.refundedLabel,
  'partially_refunded' => context.l10n.partiallyRefundedLabel,
  'failed' => context.l10n.paymentFailedLabel,
  _ => context.l10n.noFinancialAccess,
};

String accessLabel(BuildContext context, String? state) => switch (state) {
  'payment_required' => context.l10n.accessPaymentRequired,
  'upcoming' => context.l10n.accessUpcoming,
  'used' => context.l10n.accessUsed,
  'exhausted' => context.l10n.accessExhausted,
  'available' => context.l10n.confirmCheckIn,
  'awaiting_confirmation' => context.l10n.statusPending,
  'expired' => context.l10n.statusExpired,
  _ => context.l10n.accessRevoked,
};

class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, this.onTap});
  final OperationalBooking booking;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${operationStatus(context, booking.status)}${booking.paymentState == null ? '' : ' · ${bookingPaymentLabel(context, booking)}'}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.brand,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${booking.customerName} · ${booking.resourceName ?? booking.packageName ?? booking.placeName}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '${dateTimeLabel(context, booking.starts)} — ${dateTimeLabel(context, booking.ends)} · ${booking.placeName}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            if (booking.total != null) ...[
              const SizedBox(height: 6),
              Text(
                '${money(context, booking.total!)} · ${context.l10n.bookingDetailsTitle}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.brand,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class OwnerQrIcon extends StatelessWidget {
  const OwnerQrIcon({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: Stack(
      children: [
        Positioned(
          left: 1.6,
          top: 1.6,
          child: OwnerDesignIcon('qr-finder', size: 6.8),
        ),
        Positioned(
          left: 11.6,
          top: 1.6,
          child: OwnerDesignIcon('qr-finder', size: 6.8),
        ),
        Positioned(
          left: 1.6,
          top: 11.6,
          child: OwnerDesignIcon('qr-finder', size: 6.8),
        ),
        Positioned(
          left: 11.6,
          top: 11.6,
          child: OwnerDesignIcon('qr-data', size: 6.8),
        ),
      ],
    ),
  );
}
