import '../../../../l10n/localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design/app_theme.dart';
import '../../domain/venue.dart';
import '../../domain/opening_hours.dart';
import 'place_widgets.dart';

/// Refreshes at minute boundaries, including when Riyadh crosses midnight.
final openingHoursClockProvider = Provider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  final timer = Timer(
    Duration(milliseconds: 60000 - now.second * 1000 - now.millisecond),
    ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
  return now;
});

void showWorkingHours(BuildContext context, Venue place) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: WorkingHoursSheet(place: place),
    ),
  );
}

class TodayWorkingHours extends ConsumerWidget {
  const TodayWorkingHours({super.key, required this.place});
  final Venue place;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(openingHoursClockProvider);
    final day = WeeklyHours.today(now);
    final schedule = place.schedule;
    return Semantics(
      button: true,
      label: context.l10n.viewWeeklyOpeningHours,
      child: InkWell(
        onTap: () => showWorkingHours(context, place),
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      DetailText(
                        context.l10n.todaySHours(
                          (WeeklyHours.days(context.l10n)[day]).toString(),
                        ),
                        size: 13,
                        bold: true,
                      ),
                      DetailText(
                        schedule.labelFor(day, context.l10n),
                        size: 12,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(child: PlaceIcon('IconClock', size: 22)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WorkingHoursSheet extends ConsumerWidget {
  const WorkingHoursSheet({super.key, required this.place});
  final Venue place;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(openingHoursClockProvider);
    final today = WeeklyHours.today(now);
    final schedule = place.schedule;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(child: PlaceIcon('IconClock', size: 24)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      DetailText(
                        context.l10n.openingHours,
                        size: 22,
                        bold: true,
                      ),
                      DetailText(place.name, size: 12, color: AppColors.muted),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: DetailText(
                    context.l10n.close,
                    size: 12,
                    color: AppColors.brand,
                    bold: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: schedule.periods.isEmpty
                          ? AppColors.muted
                          : schedule.isOpenAt(now)
                          ? AppColors.brand
                          : AppColors.muted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DetailText(
                      schedule.statusAt(now, context.l10n),
                      size: 13,
                      bold: true,
                      color: schedule.isOpenAt(now)
                          ? AppColors.brand
                          : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            for (var day = 0; day < 7; day++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  label: day == today
                      ? context.l10n.today(
                          (WeeklyHours.days(context.l10n)[day]).toString(),
                        )
                      : WeeklyHours.days(context.l10n)[day],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: day == today ? AppColors.soft : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: day == today ? AppColors.brand : AppColors.line,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 5,
                            children: [
                              DetailText(
                                WeeklyHours.days(context.l10n)[day],
                                size: 14,
                                bold: day == today,
                              ),
                              if (day == today)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.lime,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: DetailText(
                                    context.l10n.today2,
                                    size: 10,
                                    bold: true,
                                    color: AppColors.brand,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 7,
                          child: DetailText(
                            schedule.labelFor(day, context.l10n),
                            size: 12,
                            bold: day == today,
                            color: day == today
                                ? AppColors.brand
                                : AppColors.muted,
                            align: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            DetailText(
              context.l10n.allTimesAreInRiyadhTime,
              size: 11,
              color: AppColors.muted,
              align: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
