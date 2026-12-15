import 'dart:async';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../app/providers.dart';
import '../../core/pagination/page.dart';
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_list.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import 'place_screens.dart';
import 'place_services.dart';
import 'place_widgets.dart';

class AmenitiesScreen extends ConsumerStatefulWidget {
  const AmenitiesScreen({super.key, required this.place, this.preview = false});
  final OwnerPlace place;
  final bool preview;
  @override
  ConsumerState<AmenitiesScreen> createState() => _AmenitiesScreenState();
}

class _AmenitiesScreenState extends ConsumerState<AmenitiesScreen>
    with EditorState<AmenitiesScreen> {
  late final PagedController<ReferenceItem> items;
  final changes = <int, bool>{};
  Timer? debounce;
  bool get editable =>
      !widget.preview && ref.read(ownerContextProvider).allows('places.manage');
  @override
  void initState() {
    super.initState();
    final org = ref.read(ownerContextProvider).organization!.id;
    items = PagedController(
      loadPage: (query) => widget.preview
          ? ref
                .read(ownerRepositoryProvider)
                .placeAmenities(org, widget.place.id, query)
          : ref
                .read(ownerRepositoryProvider)
                .amenityOptions(org, widget.place.id, query),
      idOf: (item) => item.id,
    );
    unawaited(items.refresh());
  }

  @override
  void dispose() {
    debounce?.cancel();
    items.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final org = ref.read(ownerContextProvider).organization!.id;
    final success = await saveOperation(() async {
      await ref.read(ownerRepositoryProvider).savePlace(org, {
        'expected_version': widget.place.version,
        'amenity_add_ids': [
          for (final entry in changes.entries)
            if (entry.value) entry.key,
        ],
        'amenity_remove_ids': [
          for (final entry in changes.entries)
            if (!entry.value) entry.key,
        ],
      }, place: widget.place.id);
      ref.read(placeChangesProvider.notifier).changed();
    });
    if (success && mounted) context.go('/places/${widget.place.id}');
  }

  @override
  Widget build(BuildContext context) => PlacePage(
    title: context.l10n.amenities,
    subtitle: widget.place.name,
    footer: editable
        ? FilledButton(
            onPressed: busy || changes.isEmpty ? null : submit,
            child: Text(context.l10n.save),
          )
        : null,
    child: Column(
      children: [
        if (!widget.preview)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: TextField(
              maxLength: 100,
              decoration: InputDecoration(labelText: context.l10n.search),
              onChanged: (value) {
                debounce?.cancel();
                debounce = Timer(
                  const Duration(milliseconds: 300),
                  () => items.refresh(
                    query: PageQuery(
                      filters: {
                        if (value.trim().isNotEmpty) 'search': value.trim(),
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        Expanded(
          child: PagedList<ReferenceItem>(
            controller: items,
            emptyMessage: context.l10n.noAmenities,
            itemBuilder: (context, item) => CheckboxListTile(
              title: Text(item.name),
              value: widget.preview || (changes[item.id] ?? item.selected),
              onChanged: !editable || busy
                  ? null
                  : (selected) {
                      if (changes.length >= 100 &&
                          !changes.containsKey(item.id)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.l10n.amenityLimit)),
                        );
                        return;
                      }
                      setState(() {
                        if (selected == item.selected) {
                          changes.remove(item.id);
                        } else {
                          changes[item.id] = selected!;
                        }
                      });
                      changed();
                    },
            ),
          ),
        ),
        feedback(),
      ],
    ),
  );
}

class PublicationScreen extends ConsumerStatefulWidget {
  const PublicationScreen({super.key, required this.place});
  final OwnerPlace place;
  @override
  ConsumerState<PublicationScreen> createState() => _PublicationScreenState();
}

class _PublicationScreenState extends ConsumerState<PublicationScreen>
    with EditorState<PublicationScreen> {
  late String status = widget.place.status;
  Future<void> submit() async {
    if (!await confirmAction(
      context,
      title: status == 'published'
          ? context.l10n.publishPlace
          : status == 'archived'
          ? context.l10n.archivePlace
          : context.l10n.draftPlace,
      subject: widget.place.name,
      message: context.l10n.publicationBody,
    )) {
      return;
    }
    final success = await saveOperation(() async {
      await ref.read(ownerRepositoryProvider).savePlace(
        ref.read(ownerContextProvider).organization!.id,
        {'status': status, 'expected_version': widget.place.version},
        place: widget.place.id,
      );
      ref.read(placeChangesProvider.notifier).changed();
    });
    if (success && mounted) context.go('/places/${widget.place.id}');
  }

  @override
  Widget build(BuildContext context) => PlacePage(
    title: context.l10n.publication,
    subtitle:
        '${widget.place.name} · ${ref.watch(ownerContextProvider).organization?.name ?? ''}',
    footer: FilledButton(
      onPressed: busy ? null : () => context.go('/places/${widget.place.id}'),
      child: Text(context.l10n.backToPlace),
    ),
    child: FormScrollView(
      children: [
        OwnerValue(
          label: context.l10n.status,
          value: placeStatus(context, widget.place.status),
        ),
        const SizedBox(height: 20),
        for (final action in <(String, String)>[
          ('published', context.l10n.publishPlace),
          ('draft', context.l10n.draftPlace),
          ('archived', context.l10n.archivePlace),
        ]) ...[
          OutlinedButton(
            onPressed: busy || action.$1 == widget.place.status
                ? null
                : () {
                    status = action.$1;
                    submit();
                  },
            child: Text(action.$2),
          ),
          const SizedBox(height: 20),
        ],
        feedback(),
      ],
    ),
  );
}

class LocationEditorScreen extends ConsumerStatefulWidget {
  const LocationEditorScreen({super.key, required this.place});
  final OwnerPlace place;
  @override
  ConsumerState<LocationEditorScreen> createState() =>
      _LocationEditorScreenState();
}

class _LocationEditorScreenState extends ConsumerState<LocationEditorScreen>
    with EditorState<LocationEditorScreen> {
  final form = GlobalKey<FormState>();
  late final fields = <String, TextEditingController>{
    'city': TextEditingController(text: widget.place.city),
    'district': TextEditingController(text: widget.place.district),
    'address': TextEditingController(text: widget.place.address),
    'latitude': TextEditingController(
      text: widget.place.latitude?.toString() ?? '',
    ),
    'longitude': TextEditingController(
      text: widget.place.longitude?.toString() ?? '',
    ),
  };
  late final Future<bool> configured = ref
      .read(ownerLocationProvider)
      .mapsConfigured();
  GoogleMapController? map;
  VoidCallback? finishNative;
  String? locationError;
  bool locating = false;
  LocationPoint get point => LocationPoint(
    double.tryParse(fields['latitude']!.text) ?? 24.7136,
    double.tryParse(fields['longitude']!.text) ?? 46.6753,
  );
  void setPoint(LocationPoint value) {
    if (!mounted) return;
    setState(() {
      fields['latitude']!.text = value.latitude.toStringAsFixed(7);
      fields['longitude']!.text = value.longitude.toStringAsFixed(7);
    });
    changed();
    map?.animateCamera(
      CameraUpdate.newLatLng(LatLng(value.latitude, value.longitude)),
    );
  }

  Future<void> locate({bool search = false}) async {
    if (locating) return;
    finishNative ??= ref.read(ownerContextProvider).deferNativeResume();
    setState(() {
      locating = true;
      locationError = null;
    });
    try {
      final service = ref.read(ownerLocationProvider);
      if (search) {
        final found = await service.search(
          '${fields['address']!.text}, ${fields['city']!.text}, Saudi Arabia',
        );
        if (found.isEmpty) throw StateError('No location');
        setPoint(found.first);
      } else {
        setPoint(await service.current());
      }
    } catch (_) {
      if (mounted) {
        setState(() => locationError = context.l10n.locationUnavailable);
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final lat = fields['latitude']!.text.trim(),
        lng = fields['longitude']!.text.trim();
    if (lat.isEmpty != lng.isEmpty) {
      setState(() => locationError = context.l10n.invalidNumber);
      return;
    }
    final success = await saveOperation(() async {
      await ref
          .read(ownerRepositoryProvider)
          .savePlace(ref.read(ownerContextProvider).organization!.id, {
            'city': fields['city']!.text.trim(),
            'district': fields['district']!.text.trim(),
            'address': fields['address']!.text.trim(),
            'latitude': lat.isEmpty ? null : double.parse(lat),
            'longitude': lng.isEmpty ? null : double.parse(lng),
            'expected_version': widget.place.version,
          }, place: widget.place.id);
      ref.read(placeChangesProvider.notifier).changed();
    });
    if (success && mounted) context.go('/places/${widget.place.id}');
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    map?.dispose();
    finishNative?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PlacePage(
    title: context.l10n.location,
    subtitle: widget.place.name,
    footer: FilledButton(
      onPressed: busy ? null : submit,
      child: Text(context.l10n.save),
    ),
    child: Form(
      key: form,
      child: FormScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          FutureBuilder<bool>(
            future: configured,
            builder: (context, snapshot) => snapshot.data == true
                ? SizedBox(
                    height: 330,
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(point.latitude, point.longitude),
                        zoom: 14,
                      ),
                      onMapCreated: (controller) => map = controller,
                      onTap: (latLng) => setPoint(
                        LocationPoint(latLng.latitude, latLng.longitude),
                      ),
                      markers: {
                        Marker(
                          markerId: const MarkerId('place'),
                          position: LatLng(point.latitude, point.longitude),
                          draggable: true,
                          onDragEnd: (latLng) => setPoint(
                            LocationPoint(latLng.latitude, latLng.longitude),
                          ),
                        ),
                      },
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                    ),
                  )
                : OwnerSurface(
                    color: AppColors.soft,
                    border: false,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 40,
                          color: AppColors.brand,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.mapUnavailable,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 20),

          for (final item in <(String, String)>[
            ('city', context.l10n.city),
            ('district', context.l10n.district),
            ('address', context.l10n.address),
            ('latitude', context.l10n.latitude),
            ('longitude', context.l10n.longitude),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextFormField(
                key: Key(item.$1),
                controller: fields[item.$1],
                enabled: !busy,
                maxLength: item.$1 == 'latitude' || item.$1 == 'longitude'
                    ? 20
                    : 255,
                decoration: InputDecoration(
                  labelText: item.$2,
                  errorText: fieldError(item.$1),
                ),
                keyboardType: item.$1 == 'latitude' || item.$1 == 'longitude'
                    ? const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      )
                    : TextInputType.text,
                onChanged: (_) => changed(),
                validator: (value) => item.$1 == 'latitude'
                    ? numberValidation(context, value, -90, 90, optional: true)
                    : item.$1 == 'longitude'
                    ? numberValidation(
                        context,
                        value,
                        -180,
                        180,
                        optional: true,
                      )
                    : item.$1 == 'district'
                    ? null
                    : FormValidation.required(context, value),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: busy || locating ? null : () => locate(search: true),
                child: Text(context.l10n.searchAddress),
              ),
              OutlinedButton(
                onPressed: busy || locating ? null : locate,
                child: Text(context.l10n.useCurrentLocation),
              ),
            ],
          ),
          if (locating) const LinearProgressIndicator(),
          if (locationError != null) Text(locationError!),
          const SizedBox(height: 16),
          feedback(),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}

class HoursScreen extends ConsumerStatefulWidget {
  const HoursScreen({super.key, required this.place, this.preview = false});
  final OwnerPlace place;
  final bool preview;
  @override
  ConsumerState<HoursScreen> createState() => _HoursScreenState();
}

class _HoursScreenState extends ConsumerState<HoursScreen> {
  late final PagedController<PlaceHours> hours;
  int day = DateTime.now().toUtc().add(const Duration(hours: 3)).weekday % 7;
  bool busy = false;
  Object? error;
  int get org => ref.read(ownerContextProvider).organization!.id;
  bool get editable =>
      !widget.preview && ref.read(ownerContextProvider).allows('places.manage');
  @override
  void initState() {
    super.initState();
    hours = PagedController(
      loadPage: (query) =>
          ref.read(ownerRepositoryProvider).hours(org, widget.place.id, query),
      idOf: (item) => item.id,
    );
    refresh();
  }

  Future<void> refresh() =>
      hours.refresh(query: PageQuery(filters: {'weekday': '$day'}));
  @override
  void dispose() {
    hours.dispose();
    super.dispose();
  }

  Future<void> edit([PlaceHours? hour]) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _HoursDialog(place: widget.place, weekday: day, hour: hour),
    );
    if (result == true && mounted) {
      ref.read(placeChangesProvider.notifier).changed();
      await refresh();
    }
  }

  Future<void> remove(PlaceHours hour) async {
    if (busy ||
        !await confirmAction(
          context,
          title: context.l10n.delete,
          message: context.l10n.deleteBody,
        )) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(ownerRepositoryProvider)
          .deleteHours(org, widget.place.id, hour.id);
      if (mounted) {
        await refresh();
      }
    } catch (failure) {
      if (mounted) setState(() => error = failure);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PlacePage(
    title: context.l10n.openingHours,
    subtitle:
        '${widget.place.name} · ${ref.watch(ownerContextProvider).organization?.name ?? ''}',
    footer: editable
        ? OutlinedButton(
            onPressed: busy ? null : () => edit(),
            child: Text(context.l10n.addInterval),
          )
        : null,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              Text(context.l10n.hourTimezone),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                isExpanded: true,
                itemHeight: null,
                initialValue: day,
                decoration: InputDecoration(labelText: context.l10n.weekday),
                items: [
                  for (var i = 0; i < 7; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(weekdays(context)[i]),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (value) {
                        day = value!;
                        refresh();
                      },
              ),
              if (error != null) Text(failureMessage(context, error)),
            ],
          ),
        ),
        Expanded(
          child: PagedList<PlaceHours>(
            controller: hours,
            emptyMessage: context.l10n.closed,
            itemBuilder: (context, hour) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: OwnerSurface(
                radius: 14,
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: editable && !busy ? () => edit(hour) : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              weekdays(context)[day],
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${hour.opensAt} – ${hour.closesAt}',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (editable)
                      IconButton(
                        tooltip: context.l10n.delete,
                        onPressed: busy ? null : () => remove(hour),
                        icon: const Icon(Icons.delete_outline, size: 20),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _HoursDialog extends ConsumerStatefulWidget {
  const _HoursDialog({required this.place, required this.weekday, this.hour});
  final OwnerPlace place;
  final int weekday;
  final PlaceHours? hour;
  @override
  ConsumerState<_HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends ConsumerState<_HoursDialog> {
  final form = GlobalKey<FormState>();
  late final opens = TextEditingController(
        text: widget.hour?.opensAt ?? '09:00',
      ),
      closes = TextEditingController(text: widget.hour?.closesAt ?? '22:00');
  bool busy = false;
  Object? error;
  @override
  void dispose() {
    opens.dispose();
    closes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.hour == null
          ? context.l10n.addInterval
          : context.l10n.editInterval,
    ),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in [
              (opens, context.l10n.opensAt),
              (closes, context.l10n.closesAt),
            ])
              TextFormField(
                controller: item.$1,
                enabled: !busy,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: item.$2),
                validator: (value) =>
                    RegExp(
                          r'^(?:[01]\d|2[0-3]):[0-5]\d$',
                        ).hasMatch(value ?? '') &&
                        closes.text.compareTo(opens.text) > 0
                    ? null
                    : context.l10n.invalidHours,
              ),
            if (error != null) Text(failureMessage(context, error)),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context, false),
        child: Text(context.l10n.cancel),
      ),
      TextButton(
        onPressed: busy
            ? null
            : () async {
                if (!form.currentState!.validate()) return;
                setState(() {
                  busy = true;
                  error = null;
                });
                try {
                  await ref.read(ownerRepositoryProvider).saveHours(
                    ref.read(ownerContextProvider).organization!.id,
                    widget.place.id,
                    {
                      'weekday': widget.weekday,
                      'opens_at': opens.text,
                      'closes_at': closes.text,
                    },
                    hour: widget.hour?.id,
                  );
                  if (context.mounted) Navigator.pop(context, true);
                } catch (failure) {
                  if (mounted) setState(() => error = failure);
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(context.l10n.save),
      ),
    ],
  );
}
