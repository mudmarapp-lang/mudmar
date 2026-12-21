import '../../../core/design/shimmer.dart';
import '../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/design/app_theme.dart';
import '../domain/venue.dart';
import '../domain/place_details.dart';
import 'place_screen.dart';
import 'place_support_screens.dart';
import 'widgets/place_widgets.dart';

class PlaceTimeBooking extends ConsumerStatefulWidget {
  const PlaceTimeBooking({
    super.key,
    required this.place,
    this.onSelectionChanged,
    this.initialDate,
  });
  final Venue place;
  final DateTime? initialDate;
  final void Function(PlaceResource?, PlaceSlot?)? onSelectionChanged;
  @override
  ConsumerState<PlaceTimeBooking> createState() => _PlaceTimeBookingState();
}

class _PlaceTimeBookingState extends ConsumerState<PlaceTimeBooking> {
  late final DetailFeed<PlaceResource> _resources;
  DetailFeed<PlaceSlot>? _slots;
  PlaceResource? _resource;
  int? _duration;
  PlaceSlot? _selected;
  late DateTime _date;
  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc().add(const Duration(hours: 3));
    final today = DateTime(now.year, now.month, now.day);
    final preferred = widget.initialDate;
    _date =
        preferred != null &&
            !preferred.isBefore(today) &&
            !preferred.isAfter(today.add(const Duration(days: 90)))
        ? preferred
        : today;
    _resources = DetailFeed(
      (page) => ref
          .read(placeDetailsRepositoryProvider)
          .resources(widget.place.id, page: page),
    );
    _resources.addListener(_resourceChanged);
    _resources.more();
  }

  void _resourceChanged() {
    if (_resource == null && _resources.items.isNotEmpty) {
      _resource = _resources.items.first;
      _duration = _resource!.durations.firstOrNull;
      _loadSlots();
    }
    if (mounted) setState(() {});
  }

  void _loadSlots() {
    _slots?.dispose();
    _slots = null;
    _selected = null;
    // Parent updates occur after this build or asynchronous response completes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSelectionChanged?.call(_resource, null);
    });
    if (_resource == null || _duration == null) return;
    final resource = _resource!, date = _date, duration = _duration!;
    _slots = DetailFeed(
      (page) => ref
          .read(placeDetailsRepositoryProvider)
          .slots(resource.id, date, duration, page: page),
    );
    _slots!.more();
  }

  @override
  void dispose() {
    _resources.removeListener(_resourceChanged);
    _resources.dispose();
    _slots?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc().add(const Duration(hours: 3));
    final today = DateTime(now.year, now.month, now.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (_resources.loading && _resources.items.isEmpty)
          const Shimmer(child: SkeletonBlock(56)),
        if (_resources.failed)
          DetailFeedback(
            context.l10n.unableToLoadBookingOptions,
            retry: _resources.more,
          ),
        if (!_resources.loading &&
            !_resources.failed &&
            _resources.items.isEmpty)
          DetailFeedback(context.l10n.noResourcesAvailableToBook),
        if (_resources.items.length > 1)
          DropdownButtonFormField<String>(
            initialValue: _resource?.id,
            decoration: InputDecoration(labelText: context.l10n.courtOrSpace),
            items: [
              for (final resource in _resources.items)
                DropdownMenuItem(
                  value: resource.id,
                  child: Text(resource.name),
                ),
            ],
            onChanged: (id) => setState(() {
              _resource = _resources.items.firstWhere((r) => r.id == id);
              _duration = _resource!.durations.firstOrNull;
              _loadSlots();
            }),
          ),
        if (_resources.nextPage != null && !_resources.loading)
          TextButton(
            onPressed: _resources.more,
            child: Text(context.l10n.showMoreSpaces),
          ),
        if ((_resource?.durations.length ?? 0) > 1)
          Wrap(
            spacing: 8,
            children: [
              for (final duration in _resource!.durations)
                ChoiceChip(
                  label: Text(
                    context.l10n.minutes(
                      (formatNumber(
                        duration,
                        context.l10n.localeName,
                      )).toString(),
                      duration,
                    ),
                  ),
                  selected: _duration == duration,
                  onSelected: (_) => setState(() {
                    _duration = duration;
                    _loadSlots();
                  }),
                ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: DetailText(
                '${DateFormat('MMMM', 'ar').format(_date)} ${formatNumber(_date.year, context.l10n.localeName)}',
                size: 20,
                bold: true,
              ),
            ),
            IconButton(
              tooltip: context.l10n.selectDate,
              onPressed: () async {
                final value = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: today,
                  lastDate: today.add(const Duration(days: 90)),
                );
                if (value != null && mounted) {
                  setState(() {
                    _date = value;
                    _loadSlots();
                  });
                }
              },
              icon: Text(
                context.l10n.change,
                style: TextStyle(fontSize: 12, color: AppColors.brand),
              ),
            ),
          ],
        ),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 91,
            separatorBuilder: (_, _) => const SizedBox(width: 3),
            itemBuilder: (_, i) {
              final day = today.add(Duration(days: i));
              final selected = DateUtils.isSameDay(day, _date);
              return Semantics(
                button: true,
                selected: selected,
                child: Material(
                  color: selected ? AppColors.lime : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () => setState(() {
                      _date = day;
                      _loadSlots();
                    }),
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 46,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 4,
                        children: [
                          DetailText(
                            DateFormat('EEE', 'ar').format(day),
                            size: 9,
                          ),
                          DetailText(
                            formatNumber(day.day, context.l10n.localeName),
                            bold: true,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        DetailText(context.l10n.availableTimes, size: 20, bold: true),
        if (_resource != null && _duration == null)
          DetailFeedback(context.l10n.noBookingDurationsAvailableForThisSpace),
        if (_slots != null)
          ListenableBuilder(
            listenable: _slots!,
            builder: (context, _) {
              final feed = _slots!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (final period in PlaceSlotPeriod.values)
                    if (feed.items.any((slot) => slot.period == period))
                      Column(
                        key: ValueKey('booking-period-${period.name}'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Row(
                            children: [
                              Icon(
                                switch (period) {
                                  PlaceSlotPeriod.morning =>
                                    Icons.wb_sunny_outlined,
                                  PlaceSlotPeriod.afternoon =>
                                    Icons.wb_twilight,
                                  PlaceSlotPeriod.evening =>
                                    Icons.nightlight_outlined,
                                },
                                size: 18,
                                color: AppColors.brand,
                              ),
                              const SizedBox(width: 8),
                              DetailText(
                                period.label(context.l10n),
                                size: 15,
                                bold: true,
                              ),
                            ],
                          ),
                          LayoutBuilder(
                            builder: (context, constraints) => Wrap(
                              spacing: 8,
                              runSpacing: 16,
                              children: [
                                for (final slot in feed.items.where(
                                  (slot) => slot.period == period,
                                ))
                                  SizedBox(
                                    width: (constraints.maxWidth - 16) / 3,
                                    height: 66,
                                    child: Semantics(
                                      button: true,
                                      enabled: slot.available,
                                      selected: identical(slot, _selected),
                                      child: Opacity(
                                        opacity: slot.available ? 1 : .45,
                                        child: Material(
                                          color: identical(slot, _selected)
                                              ? AppColors.lime
                                              : Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          child: InkWell(
                                            onTap: !slot.available
                                                ? null
                                                : () {
                                                    setState(
                                                      () => _selected = slot,
                                                    );
                                                    widget.onSelectionChanged
                                                        ?.call(_resource, slot);
                                                  },
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              spacing: 3,
                                              children: [
                                                DetailText(
                                                  slot.timeLabel(context.l10n),
                                                  size: 13,
                                                  bold: true,
                                                ),
                                                DetailText(
                                                  slot.available
                                                      ? context.l10n.sar2(
                                                          (formatNumber(
                                                            slot.price,
                                                            context
                                                                .l10n
                                                                .localeName,
                                                          )).toString(),
                                                        )
                                                      : context.l10n.booked,
                                                  size: 10,
                                                  color: AppColors.muted,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  if (feed.loading)
                    const Shimmer(
                      child: Row(
                        spacing: 8,
                        children: [
                          Expanded(child: SkeletonBlock(44)),
                          Expanded(child: SkeletonBlock(44)),
                          Expanded(child: SkeletonBlock(44)),
                        ],
                      ),
                    ),
                  if (feed.failed)
                    DetailFeedback(
                      context.l10n.unableToLoadAvailableTimes,
                      retry: feed.more,
                    ),
                  if (!feed.loading && !feed.failed && feed.items.isEmpty)
                    DetailFeedback(
                      context.l10n.noTimesAvailableOnThisDayChoose,
                    ),
                  if (!feed.loading && !feed.failed && feed.nextPage != null)
                    TextButton(
                      onPressed: feed.more,
                      child: Text(context.l10n.showMoreTimes),
                    ),
                ],
              );
            },
          ),
        if (widget.onSelectionChanged == null)
          DetailAction(
            _selected == null
                ? context.l10n.chooseDateAndTime
                : context.l10n.continueBooking,
            primary: true,
            onTap: _selected == null
                ? null
                : () => showBookingHandoff(
                    context,
                    widget.place,
                    slot: _selected,
                    resource: _resource,
                  ),
          ),
      ],
    );
  }
}
