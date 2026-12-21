import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../app/providers.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import '../../core/network/api_client.dart';
import '../../core/pagination/page.dart' hide Page;
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_selector.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import '../places/organization_screen.dart' show requestId;
import '../places/place_widgets.dart';
import 'operations_repository.dart';

import 'operation_widgets.dart';

class ManualBookingScreen extends ConsumerStatefulWidget {
  const ManualBookingScreen({super.key});
  @override
  ConsumerState<ManualBookingScreen> createState() => _ManualBookingState();
}

class _ManualBookingState extends ConsumerState<ManualBookingScreen> {
  final form = GlobalKey<FormState>();
  final customer = TextEditingController(),
      phone = TextEditingController(),
      notes = TextEditingController(),
      duration = TextEditingController(text: '60');
  final key = requestId();
  Organization? organization;
  OwnerPlace? place;
  OwnerResource? resource;
  OwnerPackage? package;
  PagedController<Json>? slots;
  Json? selectedSlot, submitted;
  DateTime date = riyadhNow();
  String type = 'slot';
  int step = 0;
  int? price;
  bool busy = false;
  Object? error;
  @override
  void initState() {
    super.initState();
    organization = ref.read(ownerContextProvider).organization;
  }

  Future<void> chooseOrganization() async {
    final selected = await showPagedSelector<Organization>(
      context,
      title: context.l10n.chooseOrganization,
      loadPage: ref.read(ownerRepositoryProvider).organizations,
      idOf: (o) => o.id,
      labelOf: (o) => o.name,
      selectedId: organization?.id,
    );
    if (selected != null && mounted) {
      setState(() {
        organization = selected;
        place = null;
        resource = null;
        package = null;
        selectedSlot = null;
        slots?.dispose();
        slots = null;
      });
    }
  }

  @override
  void dispose() {
    customer.dispose();
    phone.dispose();
    notes.dispose();
    duration.dispose();
    slots?.dispose();
    super.dispose();
  }

  Future<void> choosePlace() async {
    final selected = await showPagedSelector<OwnerPlace>(
      context,
      title: context.l10n.choosePlace,
      loadPage: (q) => ref
          .read(operationsProvider)
          .places(
            PageQuery(
              page: q.page,
              perPage: q.perPage,
              filters: {
                ...q.filters,
                if (organization != null)
                  'organization_id': '${organization!.id}',
              },
            ),
            'bookings.manage',
          ),
      idOf: (p) => p.id,
      labelOf: (p) => '${p.name} · ${p.city}',
    );
    if (selected != null && mounted) {
      setState(() {
        place = selected;
        resource = null;
        package = null;
        selectedSlot = null;
        slots?.dispose();
        slots = null;
        type = selected.bookingType == 'packages' ? 'package' : 'slot';
      });
    }
  }

  Future<void> chooseItem() async {
    if (place == null) return;
    if (type == 'slot') {
      final selected = await showPagedSelector<OwnerResource>(
        context,
        title: context.l10n.chooseResource,
        loadPage: (q) => ref
            .read(operationsProvider)
            .list(
              'owner/places/${place!.id}/booking-options/resources',
              q,
              OwnerResource.fromJson,
            ),
        idOf: (r) => r.id,
        labelOf: (r) => r.name,
      );
      if (selected != null && mounted) {
        setState(() => resource = selected);
        loadSlots();
      }
    } else {
      final selected = await showPagedSelector<OwnerPackage>(
        context,
        title: context.l10n.choosePackage,
        loadPage: (q) => ref
            .read(operationsProvider)
            .list(
              'owner/places/${place!.id}/booking-options/packages',
              q,
              OwnerPackage.fromJson,
            ),
        idOf: (p) => p.id,
        labelOf: (p) => '${p.name} · ${money(context, p.priceRiyal)}',
      );
      if (selected != null && mounted) setState(() => package = selected);
    }
  }

  void loadSlots() {
    slots?.dispose();
    slots = null;
    selectedSlot = null;
    final minutes = int.tryParse(duration.text);
    if (resource == null || minutes == null || minutes < 1 || minutes > 1440) {
      setState(() {});
      return;
    }
    final resourceId = resource!.id, placeId = place!.id;
    slots = PagedController(
      loadPage: (q) => ref
          .read(operationsProvider)
          .list(
            'owner/places/$placeId/resources/$resourceId/availability',
            q,
            (j) => j,
          ),
      idOf: (j) => j['starts_at'] as String,
    );
    unawaited(
      slots!.refresh(
        query: PageQuery(
          filters: {'date': dateKey(date), 'duration_minutes': '$minutes'},
        ),
      ),
    );
    setState(() {});
  }

  Json get bookingInput => {
    'type': type,
    if (type == 'slot') ...{
      'resource_id': resource!.id,
      'starts_at': selectedSlot!['starts_at'],
      'duration_minutes': int.parse(duration.text),
    },
    if (type == 'package') 'package_id': package!.id,
    'notes': notes.text.trim(),
  };
  Future<void> next() async {
    if (busy) return;
    if (step == 0) {
      if (!form.currentState!.validate() || place == null) {
        setState(() => error = const ApiFailure(ApiFailureKind.validation));
        return;
      }
      FocusScope.of(context).unfocus();
      setState(() {
        step = 1;
        error = null;
      });
      return;
    }
    if (step == 1 &&
        ((type == 'slot' && selectedSlot == null) ||
            (type == 'package' && package == null))) {
      setState(() => error = const ApiFailure(ApiFailureKind.validation));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (step == 1) {
        final quote = await ref
            .read(operationsProvider)
            .quote(place!.id, bookingInput);
        if (mounted) {
          setState(() {
            price = quote['price_riyal'] as int;
            step = 2;
          });
        }
      } else {
        submitted ??= {
          ...bookingInput,
          'customer_name': customer.text.trim(),
          'customer_phone': phone.text.trim(),
          'expected_price_riyal': price,
          'idempotency_key': key,
        };
        final booking = await ref
            .read(operationsProvider)
            .create(place!.id, submitted!);
        if (mounted) {
          setState(() => submitted = null);
          context.replace('/bookings/${booking.id}');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          if (e is ApiFailure &&
              [400, 403, 404, 409, 410, 422].contains(e.statusCode)) {
            submitted = null;
            step = 1;
            price = null;
          }
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy && submitted == null,
    child: PlacePage(
      title: context.l10n.manualBookingTitle,
      subtitle: switch (step) {
        0 => context.l10n.bookingStepOne,
        1 => context.l10n.bookingStepTwo,
        _ => context.l10n.bookingStepThree,
      },
      actions: [
        if (step > 0)
          IconButton(
            tooltip: context.l10n.backToPlace,
            onPressed: busy || submitted != null
                ? null
                : () => setState(() {
                    step--;
                    error = null;
                  }),
            icon: const Icon(Icons.undo),
          ),
      ],
      footer: FilledButton(
        onPressed: busy ? null : next,
        child: Text(
          busy
              ? context.l10n.loading
              : submitted != null
              ? context.l10n.retry
              : step == 0
              ? context.l10n.chooseBooking
              : step == 1
              ? context.l10n.reviewBooking
              : context.l10n.confirmBooking,
        ),
      ),
      child: Form(
        key: form,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollUpdateNotification &&
                n.metrics.extentAfter < 160 &&
                n.dragDetails != null &&
                slots?.error == null &&
                step == 1) {
              slots?.loadMore();
            }
            return false;
          },
          child: FormScrollView(
            children: [
              Offstage(
                offstage: step != 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OwnerMenuRow(
                      title:
                          organization?.name ?? context.l10n.chooseOrganization,
                      subtitle: context.l10n.organizations,
                      onTap: chooseOrganization,
                    ),
                    const SizedBox(height: 12),
                    OwnerMenuRow(
                      key: const Key('manual-place'),
                      title: place?.name ?? context.l10n.choosePlace,
                      subtitle: context.l10n.places,
                      onTap: choosePlace,
                    ),
                    const SizedBox(height: 12),
                    OwnerFieldLabel(
                      label: context.l10n.customerName,
                      child: TextFormField(
                        key: const Key('manual-customer'),
                        controller: customer,
                        maxLength: 255,
                        decoration: const InputDecoration(counterText: ''),
                        validator: (v) => FormValidation.required(context, v),
                      ),
                    ),
                    const SizedBox(height: 20),
                    OwnerFieldLabel(
                      label: context.l10n.phone,
                      child: TextFormField(
                        key: const Key('manual-phone'),
                        controller: phone,
                        maxLength: 16,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(counterText: ''),
                        validator: (v) =>
                            RegExp(
                              r'^(?:0?5[0-9]{8}|\+9665[0-9]{8})$',
                            ).hasMatch(v?.trim() ?? '')
                            ? null
                            : context.l10n.validationError,
                      ),
                    ),
                    const SizedBox(height: 20),
                    OwnerSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(context.l10n.bookingType),
                          const SizedBox(height: 12),
                          for (final option in [
                            ('slot', context.l10n.slotsOnly),
                            ('package', context.l10n.packagesOnly),
                          ])
                            if (place == null ||
                                place!.bookingType == 'both' ||
                                (place!.bookingType == 'slots'
                                    ? option.$1 == 'slot'
                                    : option.$1 == 'package'))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ChoiceChip(
                                  label: Text(option.$2),
                                  selected: type == option.$1,
                                  onSelected: (_) => setState(() {
                                    type = option.$1;
                                    selectedSlot = null;
                                    package = null;
                                  }),
                                ),
                              ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    OwnerFieldLabel(
                      label: context.l10n.bookingNotes,
                      child: TextFormField(
                        controller: notes,
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 2000,
                        decoration: const InputDecoration(counterText: ''),
                      ),
                    ),
                  ],
                ),
              ),
              if (step == 1) ...[
                OwnerValue(label: context.l10n.places, value: place!.name),
                const SizedBox(height: 12),
                OwnerMenuRow(
                  title: type == 'slot'
                      ? resource?.name ?? context.l10n.chooseResource
                      : package?.name ?? context.l10n.choosePackage,
                  onTap: chooseItem,
                ),
                if (type == 'slot') ...[
                  const SizedBox(height: 12),
                  OwnerMenuRow(
                    title: DateFormat.yMMMMd(
                      Localizations.localeOf(context).languageCode,
                    ).format(date),
                    onTap: () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(
                          riyadhNow().year,
                          riyadhNow().month,
                          riyadhNow().day,
                        ),
                        lastDate: riyadhNow().add(const Duration(days: 90)),
                      );
                      if (selected != null && mounted) {
                        date = selected;
                        loadSlots();
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  OwnerFieldLabel(
                    label: context.l10n.durationMinutes,
                    child: TextField(
                      controller: duration,
                      onChanged: (_) => setState(() {
                        selectedSlot = null;
                        slots?.dispose();
                        slots = null;
                      }),
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => loadSlots(),
                      decoration: InputDecoration(
                        counterText: '',
                        suffixIcon: IconButton(
                          tooltip: context.l10n.reload,
                          onPressed: loadSlots,
                          icon: const Icon(Icons.refresh),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.availableTimes,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  if (slots != null)
                    ListenableBuilder(
                      listenable: slots!,
                      builder: (context, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final slot in slots!.items)
                                SizedBox(
                                  width: 100,
                                  child: ChoiceChip(
                                    label: Text(
                                      timeLabel(
                                        context,
                                        DateTime.parse(
                                          slot['starts_at'] as String,
                                        ),
                                      ),
                                    ),
                                    selected:
                                        selectedSlot?['starts_at'] ==
                                        slot['starts_at'],
                                    onSelected: slot['available'] == true
                                        ? (_) => setState(
                                            () => selectedSlot = slot,
                                          )
                                        : null,
                                  ),
                                ),
                            ],
                          ),
                          if (slots!.loading)
                            Semantics(
                              label: context.l10n.loading,
                              liveRegion: true,
                              child: const Shimmer(
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    SkeletonBlock(40, width: 100),
                                    SkeletonBlock(40, width: 100),
                                    SkeletonBlock(40, width: 100),
                                  ],
                                ),
                              ),
                            ),
                          if (slots!.error != null)
                            StatusView(
                              message: operationFailure(context, slots!.error),
                              onRetry: slots!.loadMore,
                            ),
                          if (!slots!.loading &&
                              slots!.items.isEmpty &&
                              slots!.error == null)
                            Text(context.l10n.noAvailableTimes),
                          if (slots!.hasMore &&
                              !slots!.loading &&
                              slots!.error == null)
                            TextButton(
                              onPressed: slots!.loadMore,
                              child: Text(context.l10n.loadMore),
                            ),
                        ],
                      ),
                    ),
                ],
                if (package != null) ...[
                  const SizedBox(height: 16),
                  OwnerValue(
                    label: context.l10n.bookingTotal,
                    value: money(context, package!.priceRiyal),
                  ),
                ],
              ],
              if (step == 2) ...[
                OwnerValue(
                  label: context.l10n.customerName,
                  value: customer.text,
                ),
                const SizedBox(height: 12),
                OwnerValue(label: context.l10n.places, value: place!.name),
                const SizedBox(height: 12),
                OwnerValue(
                  label: context.l10n.bookingType,
                  value: type == 'slot'
                      ? '${resource!.name} · ${timeLabel(context, DateTime.parse(selectedSlot!['starts_at'] as String))}'
                      : package!.name,
                ),
                const SizedBox(height: 12),
                OwnerValue(
                  label: context.l10n.bookingTotal,
                  value: money(context, price!),
                ),
                const SizedBox(height: 16),
                Text(
                  context.l10n.payOnArrivalNote,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    submitted != null
                        ? context.l10n.unknownWriteResult
                        : operationFailure(context, error),
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
