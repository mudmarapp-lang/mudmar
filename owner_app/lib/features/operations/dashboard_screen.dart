import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../app/providers.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_selector.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import 'operations_repository.dart';

import 'operation_widgets.dart';

class OwnerDashboard extends ConsumerStatefulWidget {
  const OwnerDashboard({super.key});
  @override
  ConsumerState<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends ConsumerState<OwnerDashboard> {
  Organization? selected;
  late Future<DashboardData> future;
  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = ref
        .read(operationsProvider)
        .dashboard(organization: selected?.id, date: dateKey(riyadhNow()));
  }

  Future<void> refresh() async {
    setState(load);
    try {
      await future;
    } catch (_) {
      /* FutureBuilder renders the failure. */
    }
  }

  Future<void> chooseScope() async {
    final all = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(context.l10n.allOrganizations),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              title: Text(context.l10n.chooseOrganization),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (all == null || !mounted) return;
    if (all) {
      setState(() {
        selected = null;
        load();
      });
      return;
    }
    final org = await showPagedSelector<Organization>(
      context,
      title: context.l10n.chooseOrganization,
      loadPage: ref.read(ownerRepositoryProvider).organizations,
      idOf: (o) => o.id,
      labelOf: (o) => o.name,
      selectedId: selected?.id,
    );
    if (org != null && mounted) {
      setState(() {
        selected = org;
        load();
      });
    }
  }

  Widget metric(String title, String value, String detail) => OwnerSurface(
    radius: 20,
    border: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          detail,
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    children: [
      OwnerHeader(
        title: context.l10n.yourDay,
        subtitle:
            '${DateFormat('EEEE، d MMMM y', Localizations.localeOf(context).languageCode).format(riyadhNow())} · ${selected?.name ?? context.l10n.allOrganizations}',
        actions: [
          IconButton(
            tooltip: context.l10n.requestsTitle,
            onPressed: () => context.go('/requests'),
            icon: const OwnerDesignIcon('bell', size: 24),
          ),
        ],
      ),
      Expanded(
        child: FutureBuilder<DashboardData>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return OwnerSkeletonList(label: context.l10n.loading);
            }
            if (snapshot.hasError) {
              return StatusView(
                message: failureMessage(context, snapshot.error),
                onRetry: () => setState(load),
              );
            }
            final data = snapshot.requireData;
            return RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: chooseScope,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            alignment: AlignmentDirectional.centerStart,
                          ),
                          child: Text(
                            '${selected?.name ?? context.l10n.allOrganizations} ⌄',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        context.l10n.todayLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.brand,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.lime,
                            foregroundColor: AppColors.brand,
                            minimumSize: const Size(0, 54),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'ThmanyahSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: data.can('check_in')
                              ? () async {
                                  await context.push('/check-in');
                                  if (mounted) await refresh();
                                }
                              : null,
                          icon: const OwnerQrIcon(),
                          label: Text(context.l10n.scanBooking),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 54),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            textStyle: const TextStyle(
                              fontFamily: 'ThmanyahSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: data.can('manual_booking')
                              ? () => context.push('/manual-booking').then((_) {
                                  if (mounted) setState(load);
                                })
                              : null,
                          icon: const OwnerDesignIcon('plus'),
                          label: Text(context.l10n.manualBooking),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OwnerSurface(
                    color: AppColors.brand,
                    border: false,
                    radius: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.confirmedIncome,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.lime,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          data.financial == null
                              ? '—'
                              : money(
                                  context,
                                  data.financial!['confirmed_value_riyal']
                                      as int,
                                ),
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${number(context, data.total)} ${context.l10n.confirmedBookingsToday}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: metric(
                          context.l10n.bookingsToday,
                          number(context, data.total),
                          '${number(context, data.slots)} ${context.l10n.slotsOnly} · ${number(context, data.packages)} ${context.l10n.packagesOnly}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: metric(
                          context.l10n.collectedLabel,
                          data.financial == null
                              ? '—'
                              : number(
                                  context,
                                  data.financial!['collected_riyal'] as int,
                                ),
                          data.financial == null
                              ? context.l10n.noFinancialAccess
                              : '${context.l10n.currencySar} · ${context.l10n.outstandingLabel} ${number(context, data.financial!['outstanding_riyal'] as int)}',
                        ),
                      ),
                    ],
                  ),
                  if (data.partial)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        context.l10n.financialPartial,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (data.can('requests')) ...[
                    const SizedBox(height: 12),
                    Material(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => context.go('/requests'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      '${number(context, data.pending)} ${context.l10n.pendingRequests}',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        color: AppColors.brand,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      context.l10n.reviewRequestsBody,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const OwnerDesignIcon(
                                'chevron',
                                directional: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    context.l10n.nextBooking,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  if (data.next == null)
                    OwnerSurface(
                      child: Text(
                        context.l10n.noUpcoming,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    )
                  else
                    BookingCard(
                      booking: data.next!,
                      onTap: () async {
                        await context.push('/bookings/${data.next!.id}');
                        if (mounted) await refresh();
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}
