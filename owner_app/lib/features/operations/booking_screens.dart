import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import '../../core/pagination/page.dart' hide Page;
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_list.dart';
import '../../l10n/localization.dart';
import '../places/place_widgets.dart';
import 'operations_repository.dart';

import 'operation_widgets.dart';

class OperationalBookingScreen extends ConsumerStatefulWidget {
  const OperationalBookingScreen({super.key, required this.id});
  final int id;
  @override
  ConsumerState<OperationalBookingScreen> createState() =>
      _OperationalBookingState();
}

class _OperationalBookingState extends ConsumerState<OperationalBookingScreen> {
  late Future<OperationalBooking> future;
  bool confirming = false;
  @override
  void initState() {
    super.initState();
    future = ref.read(operationsProvider).booking(widget.id);
  }

  Future<void> confirmSlot() async {
    setState(() => confirming = true);
    try {
      final booking = await ref.read(operationsProvider).confirmSlot(widget.id);
      if (mounted) setState(() => future = Future.value(booking));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failureMessage(context, error))));
      setState(() => future = ref.read(operationsProvider).booking(widget.id));
    } finally {
      if (mounted) setState(() => confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<OperationalBooking>(
    future: future,
    builder: (context, snapshot) => PlacePage(
      title: context.l10n.bookingDetailsTitle,
      subtitle: snapshot.data?.reference ?? '',
      footer: snapshot.data?.canConfirm == true
          ? FilledButton(
              onPressed: confirming ? null : confirmSlot,
              child: Text(context.l10n.confirmBooking),
            )
          : snapshot.data?.canCheckIn == true
          ? FilledButton(
              onPressed: () => context.push(
                '/check-in',
                extra: <String, Object?>{
                  'place_id': snapshot.requireData.placeId,
                  'code': snapshot.requireData.reference,
                },
              ),
              child: Text(context.l10n.confirmCheckIn),
            )
          : null,
      child: snapshot.hasError
          ? StatusView(
              message: failureMessage(context, snapshot.error),
              onRetry: () => setState(
                () => future = ref.read(operationsProvider).booking(widget.id),
              ),
            )
          : !snapshot.hasData
          ? StatusView(message: context.l10n.loading, loading: true)
          : details(context, snapshot.requireData),
    ),
  );
  Widget details(
    BuildContext context,
    OperationalBooking booking,
  ) => FormScrollView(
    children: [
      OwnerSurface(
        radius: 20,
        border: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${operationStatus(context, booking.status)} · ${paymentLabel(context, booking.paymentState)}',
              style: const TextStyle(
                color: AppColors.brand,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              booking.customerName,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              booking.customerPhone,
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      OwnerSurface(
        radius: 20,
        border: false,
        child: Column(
          children: [
            dataRow(context.l10n.places, booking.placeName),
            dataRow(
              context.l10n.bookingResource,
              booking.resourceName ?? booking.packageName ?? '—',
            ),
            dataRow(context.l10n.startTime, timeLabel(context, booking.starts)),
            dataRow(context.l10n.endTime, timeLabel(context, booking.ends)),
            if (booking.total != null)
              dataRow(
                context.l10n.bookingTotal,
                money(context, booking.total!),
              ),
            if (booking.outstanding != null)
              dataRow(
                context.l10n.outstandingLabel,
                money(context, booking.outstanding!),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (booking.collected != null)
        OutlinedButton(
          onPressed: () => context.push('/bookings/${booking.id}/payments'),
          child: Text(context.l10n.paymentRecords),
        ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => context.push('/bookings/${booking.id}/history'),
        child: Text(context.l10n.bookingHistory),
      ),
      if (booking.createdBy != null) ...[
        const SizedBox(height: 16),
        Text(
          '${context.l10n.createdBy} ${booking.createdBy}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
      if (booking.notes.isNotEmpty) ...[
        const SizedBox(height: 16),
        OwnerValue(label: context.l10n.bookingNotes, value: booking.notes),
      ],
    ],
  );
  Widget dataRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
      ],
    ),
  );
}

class BookingRecordsScreen extends ConsumerStatefulWidget {
  const BookingRecordsScreen({
    super.key,
    required this.id,
    required this.collection,
  });
  final int id;
  final String collection;
  @override
  ConsumerState<BookingRecordsScreen> createState() => _BookingRecordsState();
}

class _BookingRecordsState extends ConsumerState<BookingRecordsScreen> {
  late PagedController<Json> controller;
  @override
  void initState() {
    super.initState();
    controller = PagedController(
      loadPage: (q) => ref
          .read(operationsProvider)
          .list(
            'owner/bookings/${widget.id}/${widget.collection}',
            q,
            (j) => j,
          ),
      idOf: (j) => j['id'] as int,
    );
    unawaited(controller.refresh());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PlacePage(
    title: widget.collection == 'payments'
        ? context.l10n.paymentRecords
        : context.l10n.bookingHistory,
    child: PagedList<Json>(
      controller: controller,
      itemBuilder: (context, record) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: OwnerValue(
          label: '${record['created_at']}',
          value: widget.collection == 'payments'
              ? '${paymentLabel(context, record['status'] as String?)} · ${money(context, record['amount_riyal'] as int)}'
              : operationStatus(context, record['to_status'] as String),
        ),
      ),
    ),
  );
}
