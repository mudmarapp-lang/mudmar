import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import '../../core/network/api_client.dart';
import '../../core/pagination/page.dart' hide Page;
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_list.dart';
import '../../l10n/localization.dart';
import '../places/place_widgets.dart';
import 'operations_repository.dart';

import 'operation_widgets.dart';

class RequestListScreen extends ConsumerStatefulWidget {
  const RequestListScreen({super.key});
  @override
  ConsumerState<RequestListScreen> createState() => _RequestListState();
}

class _RequestListState extends ConsumerState<RequestListScreen> {
  late PagedController<Json> controller;
  String status = 'pending';
  @override
  void initState() {
    super.initState();
    controller = PagedController(
      loadPage: (query) => ref
          .read(operationsProvider)
          .list('owner/booking-requests', query, (j) => j),
      idOf: (j) => j['id'] as int,
    );
    unawaited(refresh());
  }

  Future<void> refresh() =>
      controller.refresh(query: PageQuery(filters: {'status': status}));
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      OwnerHeader(
        title: context.l10n.requestsTitle,
        subtitle: context.l10n.reviewRequestsBody,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Wrap(
          spacing: 8,
          children: [
            for (final item in [
              ('pending', context.l10n.pendingRequestStatus),
              ('accepted', context.l10n.acceptedRequestStatus),
              ('rejected', context.l10n.rejectedRequestStatus),
            ])
              ChoiceChip(
                label: Text(item.$2),
                selected: status == item.$1,
                onSelected: (_) {
                  setState(() => status = item.$1);
                  refresh();
                },
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: PagedList<Json>(
          controller: controller,
          emptyMessage: context.l10n.noPendingRequests,
          itemBuilder: (context, entry) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: OwnerMenuRow(
              title: '${entry['customer_name']} · ${entry['place_name']}',
              subtitle:
                  '${entry['quoted_price_riyal'] == null ? '' : money(context, entry['quoted_price_riyal'] as int)} · ${context.l10n.requestReview}',
              onTap: () async {
                await context.push('/requests/${entry['id']}');
                if (mounted) await refresh();
              },
            ),
          ),
        ),
      ),
    ],
  );
}

class RequestDetailScreen extends ConsumerStatefulWidget {
  const RequestDetailScreen({super.key, required this.id});
  final int id;
  @override
  ConsumerState<RequestDetailScreen> createState() => _RequestDetailState();
}

class _RequestDetailState extends ConsumerState<RequestDetailScreen> {
  late Future<Json> future;
  final reason = TextEditingController();
  bool busy = false, rejecting = false, denied = false;
  Object? error;
  @override
  void initState() {
    super.initState();
    future = ref.read(operationsProvider).request(widget.id);
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> decide() async {
    if (busy) return;
    if (rejecting && reason.text.trim().length < 3) {
      setState(() => error = const ApiFailure(ApiFailureKind.validation));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await ref
          .read(operationsProvider)
          .decide(widget.id, reason: rejecting ? reason.text.trim() : null);
      if (mounted) {
        setState(() {
          future = Future.value(result);
          rejecting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          denied = e is ApiFailure && [403, 404].contains(e.statusCode);
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: future,
    builder: (context, snapshot) {
      if (denied) {
        return PlacePage(
          title: context.l10n.accessDenied,
          child: StatusView(message: failureMessage(context, error)),
        );
      }
      final entry = snapshot.connectionState == ConnectionState.done
          ? snapshot.data
          : null;
      return PlacePage(
        title: context.l10n.requestReview,
        subtitle: entry == null ? '' : '#RQ-${entry['id']}',
        footer: entry?['status'] == 'pending'
            ? FilledButton(
                onPressed: busy ? null : decide,
                child: Text(
                  rejecting
                      ? context.l10n.rejectRequest
                      : context.l10n.acceptRequest,
                ),
              )
            : null,
        child: snapshot.hasError
            ? StatusView(
                message: failureMessage(context, snapshot.error),
                onRetry: () => setState(
                  () =>
                      future = ref.read(operationsProvider).request(widget.id),
                ),
              )
            : entry == null
            ? StatusView(message: context.l10n.loading, loading: true)
            : FormScrollView(
                children: [
                  OwnerSurface(
                    radius: 20,
                    border: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          entry['customer_name'] as String,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(entry['place_name'] as String),
                        if (entry['quoted_price_riyal'] != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            money(context, entry['quoted_price_riyal'] as int),
                            style: const TextStyle(
                              color: AppColors.brand,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  OwnerValue(
                    label: context.l10n.status,
                    value: switch (entry['status']) {
                      'accepted' => context.l10n.acceptedRequestStatus,
                      'rejected' => context.l10n.rejectedRequestStatus,
                      'expired' => context.l10n.requestExpired,
                      _ => context.l10n.pendingRequestStatus,
                    },
                  ),
                  if (entry['resource_name'] != null ||
                      entry['package_name'] != null) ...[
                    const SizedBox(height: 12),
                    OwnerValue(
                      label: context.l10n.bookingResource,
                      value:
                          (entry['resource_name'] ?? entry['package_name'])
                              as String,
                    ),
                  ],
                  if (entry['starts_at'] != null) ...[
                    const SizedBox(height: 12),
                    OwnerValue(
                      label: context.l10n.startTime,
                      value: timeLabel(
                        context,
                        DateTime.parse(entry['starts_at'] as String),
                      ),
                    ),
                  ],
                  if ((entry['notes'] as String? ?? '').isNotEmpty) ...[
                    const SizedBox(height: 12),
                    OwnerValue(
                      label: context.l10n.bookingNotes,
                      value: entry['notes'] as String,
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (entry['status'] == 'pending') ...[
                    if (rejecting)
                      OwnerFieldLabel(
                        label: context.l10n.rejectionReason,
                        child: TextField(
                          controller: reason,
                          enabled: !busy,
                          maxLength: 1000,
                          minLines: 3,
                          maxLines: 5,
                        ),
                      ),
                    if (!rejecting)
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => setState(() => rejecting = true),
                        child: Text(
                          context.l10n.rejectRequest,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                  if (entry['booking_id'] != null)
                    FilledButton(
                      onPressed: () =>
                          context.push('/bookings/${entry['booking_id']}'),
                      child: Text(context.l10n.bookingDetailsTitle),
                    ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        error is ApiFailure &&
                                (error as ApiFailure).statusCode == 409
                            ? context.l10n.requestChanged
                            : operationFailure(context, error),
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                ],
              ),
      );
    },
  );
}
