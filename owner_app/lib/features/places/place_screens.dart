import 'dart:async';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/pagination/page.dart';
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_list.dart';
import '../../core/widgets/paged_selector.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import 'place_widgets.dart';

final placeChangesProvider = NotifierProvider<PlaceChanges, int>(
  PlaceChanges.new,
);

class PlaceChanges extends Notifier<int> {
  @override
  int build() => 0;
  void changed() => state++;
}

class PlacesScreen extends ConsumerStatefulWidget {
  const PlacesScreen({super.key});
  @override
  ConsumerState<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends ConsumerState<PlacesScreen> {
  late final PagedController<OwnerPlace> places;
  Timer? debounce;
  String search = '', status = '', sort = 'id:asc';
  bool filtersVisible = false;
  @override
  void initState() {
    super.initState();
    final organization = ref.read(ownerContextProvider).organization!.id;
    places = PagedController(
      loadPage: (query) =>
          ref.read(ownerRepositoryProvider).places(organization, query),
      idOf: (place) => place.id,
    );
    unawaited(refresh());
  }

  Future<void> refresh() => places.refresh(
    query: PageQuery(
      filters: {
        if (search.isNotEmpty) 'search': search,
        if (status.isNotEmpty) 'status': status,
        'sort': sort.split(':')[0],
        'direction': sort.split(':')[1],
      },
    ),
  );
  @override
  void dispose() {
    debounce?.cancel();
    places.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(placeChangesProvider, (_, _) {
      if (mounted) unawaited(refresh());
    });
    final workspace = ref.watch(ownerContextProvider);
    return ColoredBox(
      color: AppColors.paper,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              children: [
                TextField(
                  maxLength: 100,
                  decoration: InputDecoration(
                    hintText: context.l10n.search,
                    counterText: '',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: IconButton(
                      key: const Key('catalog-filters'),
                      tooltip: context.l10n.sortBy,
                      onPressed: () =>
                          setState(() => filtersVisible = !filtersVisible),
                      icon: const Icon(Icons.tune, size: 20),
                    ),
                  ),
                  onChanged: (value) {
                    search = value.trim();
                    debounce?.cancel();
                    debounce = Timer(
                      const Duration(milliseconds: 300),
                      refresh,
                    );
                  },
                ),
                const SizedBox(height: 12),
                if (filtersVisible)
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          itemHeight: null,
                          initialValue: status,

                          decoration: InputDecoration(
                            labelText: context.l10n.status,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(context.l10n.allStatuses),
                            ),
                            for (final value in [
                              'draft',
                              'published',
                              'archived',
                            ])
                              DropdownMenuItem(
                                value: value,
                                child: Text(placeStatus(context, value)),
                              ),
                          ],
                          onChanged: (value) {
                            status = value!;
                            refresh();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          itemHeight: null,
                          initialValue: sort,

                          decoration: InputDecoration(
                            labelText: context.l10n.sortBy,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'id:asc',
                              child: Text(context.l10n.oldestFirst),
                            ),
                            DropdownMenuItem(
                              value: 'id:desc',
                              child: Text(context.l10n.newestFirst),
                            ),
                            DropdownMenuItem(
                              value: 'name:asc',
                              child: Text(context.l10n.nameAscending),
                            ),
                            DropdownMenuItem(
                              value: 'name:desc',
                              child: Text(context.l10n.nameDescending),
                            ),
                          ],
                          onChanged: (value) {
                            sort = value!;
                            refresh();
                          },
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Expanded(
            child: PagedList<OwnerPlace>(
              controller: places,
              emptyMessage: context.l10n.noPlaces,
              itemBuilder: (context, place) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: OwnerSurface(
                  padding: EdgeInsets.zero,
                  child: OwnerMenuRow(
                    title: place.name,
                    subtitle:
                        '${place.city} · ${place.district}\n${placeStatus(context, place.status)}',
                    onTap: () => context.go('/places/${place.id}'),
                  ),
                ),
              ),
            ),
          ),
          if (workspace.allows('places.manage', organizationWide: true))
            OwnerActionDock(
              child: FilledButton(
                onPressed: () => context.go('/places/new'),
                child: Text(context.l10n.addPlace),
              ),
            ),
        ],
      ),
    );
  }
}

class PlaceLoader extends ConsumerStatefulWidget {
  const PlaceLoader({super.key, required this.placeId, required this.builder});
  final int placeId;
  final Widget Function(OwnerPlace, VoidCallback) builder;
  @override
  ConsumerState<PlaceLoader> createState() => _PlaceLoaderState();
}

class _PlaceLoaderState extends ConsumerState<PlaceLoader> {
  late Future<OwnerPlace> future;
  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = ref
        .read(ownerRepositoryProvider)
        .place(ref.read(ownerContextProvider).organization!.id, widget.placeId);
  }

  void reload() => setState(load);
  @override
  Widget build(BuildContext context) {
    ref.listen(placeChangesProvider, (_, _) {
      if (mounted) reload();
    });
    return FutureBuilder<OwnerPlace>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return StatusView(message: context.l10n.loading, loading: true);
        }
        if (snapshot.hasError) {
          return StatusView(
            message: failureMessage(context, snapshot.error),
            onRetry: reload,
          );
        }
        return widget.builder(snapshot.requireData, reload);
      },
    );
  }
}

class PlaceDetailsScreen extends ConsumerWidget {
  const PlaceDetailsScreen({
    super.key,
    required this.placeId,
    this.preview = false,
  });
  final int placeId;
  final bool preview;
  @override
  Widget build(BuildContext context, WidgetRef ref) => PlaceLoader(
    placeId: placeId,
    builder: (place, reload) {
      final workspace = ref.read(ownerContextProvider);
      if (!preview) {
        return PlacePage(
          title: place.name,
          subtitle:
              '${workspace.organization?.name ?? ''} · ${placeStatus(context, place.status)}',
          footer: workspace.allows('bookings.view')
              ? FilledButton(
                  onPressed: () async {
                    await workspace.selectPlace(place);
                    if (context.mounted) context.go('/bookings');
                  },
                  child: Text(context.l10n.viewPlaceBookings),
                )
              : null,
          child: FormScrollView(
            children: [
              OwnerValue(
                label: context.l10n.placeDetails,
                value: '${place.city} · ${place.district}',
              ),
              const SizedBox(height: 16),
              OwnerSurface(
                radius: 20,
                border: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.l10n.rating,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      place.rating?.toStringAsFixed(1) ?? '—',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${place.reviewCount} ${context.l10n.reviewsCount}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.brand,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final item in <(String, String)>[
                if (workspace.allows('places.manage'))
                  (context.l10n.editPlace, 'edit'),
                if (workspace.allows('places.manage'))
                  (context.l10n.location, 'location'),
                (context.l10n.amenities, 'amenities'),
                (context.l10n.openingHours, 'hours'),
                (context.l10n.photos, 'photos'),
                (context.l10n.preview, 'preview'),
                if (workspace.allows('places.manage'))
                  (context.l10n.publication, 'status'),
              ]) ...[
                OwnerMenuRow(
                  title: item.$1,
                  onTap: () => context.go('/places/$placeId/${item.$2}'),
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        );
      }
      return PlacePage(
        title: preview ? context.l10n.preview : context.l10n.placeDetails,
        child: RefreshIndicator(
          onRefresh: () async => reload(),
          child: FormScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              Text(
                place.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Chip(label: Text(placeStatus(context, place.status))),
              Text('${place.city} · ${place.district}'),
              Text(place.address),
              const SizedBox(height: 16),
              PreviewPhotos(placeId: placeId),
              const SizedBox(height: 16),
              Text(
                '${context.l10n.bookingType}: ${place.bookingType == 'slots'
                    ? context.l10n.slotsOnly
                    : place.bookingType == 'both'
                    ? context.l10n.bothBookingTypes
                    : context.l10n.packagesOnly}',
              ),
              Text(
                '${context.l10n.audience}: ${place.section == 'men'
                    ? context.l10n.men
                    : place.section == 'women'
                    ? context.l10n.women
                    : context.l10n.everyone}',
              ),
              const SizedBox(height: 16),
              Text(
                place.description.isEmpty
                    ? context.l10n.noPreviewDescription
                    : place.description,
              ),
              const SizedBox(height: 16),
              Text(
                place.rating == null
                    ? context.l10n.noRating
                    : '${context.l10n.rating}: ${place.rating} · ${context.l10n.reviewsCount}: ${place.reviewCount}',
              ),
              if (place.phone.isNotEmpty)
                ListTile(
                  title: Text(context.l10n.phone),
                  subtitle: Text(place.phone),
                ),
              if (place.whatsapp.isNotEmpty)
                ListTile(
                  title: Text(context.l10n.whatsapp),
                  subtitle: Text(place.whatsapp),
                ),
              if (!preview && workspace.allows('places.manage')) ...[
                ListTile(
                  title: Text(context.l10n.editPlace),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => context.go('/places/$placeId/edit'),
                ),
                ListTile(
                  title: Text(context.l10n.location),
                  trailing: const Icon(Icons.map_outlined),
                  onTap: () => context.go('/places/$placeId/location'),
                ),
              ],
              for (final item in <(String, String)>[
                (context.l10n.amenities, 'amenities'),
                (context.l10n.openingHours, 'hours'),
                (context.l10n.photos, 'photos'),
              ])
                ListTile(
                  title: Text(item.$1),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(
                    '/places/$placeId/${item.$2}${preview ? '?preview=true' : ''}',
                  ),
                ),
              if (!preview) ...[
                ListTile(
                  title: Text(context.l10n.preview),
                  trailing: const Icon(Icons.visibility_outlined),
                  onTap: () => context.go('/places/$placeId/preview'),
                ),
                if (workspace.allows('places.manage'))
                  ListTile(
                    title: Text(context.l10n.publication),
                    trailing: const Icon(Icons.publish),
                    onTap: () => context.go('/places/$placeId/status'),
                  ),
                if (workspace.allows('bookings.view'))
                  OutlinedButton(
                    onPressed: () async {
                      await workspace.selectPlace(place);
                      if (context.mounted) context.go('/bookings');
                    },
                    child: Text(context.l10n.selectForBookings),
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class PlaceEditorScreen extends ConsumerStatefulWidget {
  const PlaceEditorScreen({super.key, this.place, this.onReload});
  final OwnerPlace? place;
  final VoidCallback? onReload;
  @override
  ConsumerState<PlaceEditorScreen> createState() => _PlaceEditorScreenState();
}

class _PlaceEditorScreenState extends ConsumerState<PlaceEditorScreen>
    with EditorState<PlaceEditorScreen> {
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  int? categoryId;
  String categoryName = '', bookingType = 'packages', section = 'both';
  @override
  void initState() {
    super.initState();
    final place = widget.place;
    final values = {
      'name': place?.name ?? '',
      'description': place?.description ?? '',
      'city': place?.city ?? '',
      'address': place?.address ?? '',
      'district': place?.district ?? '',
      'phone': place?.phone ?? '',
      'whatsapp': place?.whatsapp ?? '',
      'cancellation_notice_hours': '${place?.cancellationNoticeHours ?? 12}',
    };
    for (final entry in values.entries) {
      fields[entry.key] = TextEditingController(text: entry.value);
    }
    categoryId = place?.categoryId;
    categoryName = place?.categoryName ?? '';
    bookingType = place?.bookingType ?? 'packages';
    section = place?.section ?? 'both';
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Widget field(
    String key,
    String label, {
    bool required = false,
    int max = 255,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: OwnerSurface(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: Key(key),
            controller: fields[key],
            enabled: !busy,
            maxLength: max,
            minLines: 1,
            maxLines: lines,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            keyboardType: key == 'cancellation_notice_hours'
                ? TextInputType.number
                : key == 'phone' || key == 'whatsapp'
                ? TextInputType.phone
                : TextInputType.text,
            decoration: InputDecoration(
              errorText: fieldError(key),
              counterText: '',
              filled: false,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
            onChanged: (_) => changed(),
            validator: (value) => key == 'cancellation_notice_hours'
                ? numberValidation(context, value, 0, 8760, whole: true)
                : required
                ? FormValidation.required(context, value)
                : null,
          ),
        ],
      ),
    ),
  );
  Future<void> submit() async {
    if (!form.currentState!.validate() ||
        categoryId == null ||
        categoryId! < 1) {
      if (categoryId == null || categoryId! < 1) {
        setState(
          () => fieldErrors['category_id'] = [context.l10n.requiredField],
        );
      }
      return;
    }
    OwnerPlace? saved;
    final organization = ref.read(ownerContextProvider).organization!.id;
    final success = await saveOperation(() async {
      saved = await ref.read(ownerRepositoryProvider).savePlace(organization, {
        for (final entry in fields.entries)
          entry.key: entry.key == 'cancellation_notice_hours'
              ? int.parse(entry.value.text)
              : entry.value.text.trim(),
        'category_id': categoryId,
        'booking_type': bookingType,
        'section': section,
        if (widget.place == null) 'status': 'draft',
        if (widget.place != null) 'expected_version': widget.place!.version,
      }, place: widget.place?.id);
      ref.read(placeChangesProvider.notifier).changed();
    });
    if (success && mounted) context.go('/places/${saved!.id}');
  }

  @override
  Widget build(BuildContext context) => PlacePage(
    title: widget.place == null
        ? context.l10n.addPlace
        : context.l10n.editPlace,
    subtitle: widget.place == null
        ? null
        : '${widget.place!.name} · ${ref.watch(ownerContextProvider).organization?.name ?? ''}',
    footer: FilledButton(
      onPressed: busy ? null : submit,
      child: Text(busy ? context.l10n.loading : context.l10n.save),
    ),
    actions: [
      if (widget.onReload != null)
        IconButton(
          tooltip: context.l10n.reload,
          onPressed: busy
              ? null
              : () async {
                  if (await ref.read(editGuardProvider).leave(context)) {
                    clean();
                    widget.onReload!();
                  }
                },
          icon: const Icon(Icons.refresh),
        ),
    ],
    child: Form(
      key: form,
      child: FormScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          field('name', context.l10n.name, required: true),
          InkWell(
            key: const Key('category-picker'),
            onTap: busy
                ? null
                : () async {
                    final selected = await showPagedSelector<ReferenceItem>(
                      context,
                      title: context.l10n.category,
                      loadPage: ref.read(ownerRepositoryProvider).categories,
                      idOf: (item) => item.id,
                      labelOf: (item) => item.name,
                      selectedId: categoryId,
                    );
                    if (selected != null && mounted) {
                      setState(() {
                        categoryId = selected.id;
                        categoryName = selected.name;
                        fieldErrors.remove('category_id');
                      });
                      changed();
                    }
                  },
            child: OwnerValue(
              label: context.l10n.category,
              value: categoryName.isNotEmpty
                  ? categoryName
                  : context.l10n.select,
            ),
          ),
          const SizedBox(height: 20),
          OwnerValue(
            label: context.l10n.organizations,
            value: ref.watch(ownerContextProvider).organization?.name ?? '',
          ),
          const SizedBox(height: 20),
          field('description', context.l10n.description, max: 10000, lines: 4),
          if (fieldError('category_id') != null)
            Text(fieldError('category_id')!),
          const SizedBox(height: 16),
          field('city', context.l10n.city, required: true),
          field('district', context.l10n.district),
          field('address', context.l10n.address, required: true),
          field('phone', context.l10n.phone, max: 30),
          field('whatsapp', context.l10n.whatsapp, max: 30),
          DropdownButtonFormField<String>(
            isExpanded: true,
            itemHeight: null,
            initialValue: bookingType,
            decoration: InputDecoration(labelText: context.l10n.bookingType),
            items: [
              DropdownMenuItem(
                value: 'packages',
                child: Text(context.l10n.packagesOnly),
              ),
              DropdownMenuItem(
                value: 'slots',
                child: Text(context.l10n.slotsOnly),
              ),
              DropdownMenuItem(
                value: 'both',
                child: Text(context.l10n.bothBookingTypes),
              ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    bookingType = value!;
                    changed();
                  },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            itemHeight: null,
            initialValue: section,
            decoration: InputDecoration(labelText: context.l10n.audience),
            items: [
              DropdownMenuItem(value: 'men', child: Text(context.l10n.men)),
              DropdownMenuItem(value: 'women', child: Text(context.l10n.women)),
              DropdownMenuItem(
                value: 'both',
                child: Text(context.l10n.everyone),
              ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    section = value!;
                    changed();
                  },
          ),
          const SizedBox(height: 16),
          field(
            'cancellation_notice_hours',
            context.l10n.cancellationHours,
            max: 4,
          ),
          feedback(),
        ],
      ),
    ),
  );
}

class PreviewPhotos extends ConsumerStatefulWidget {
  const PreviewPhotos({super.key, required this.placeId});
  final int placeId;
  @override
  ConsumerState<PreviewPhotos> createState() => _PreviewPhotosState();
}

class _PreviewPhotosState extends ConsumerState<PreviewPhotos> {
  late Future<Page<PlacePhoto>> future;
  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = ref
        .read(ownerRepositoryProvider)
        .photos(
          ref.read(ownerContextProvider).organization!.id,
          widget.placeId,
          PageQuery(perPage: 3),
        );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Page<PlacePhoto>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Semantics(
          label: context.l10n.loading,
          liveRegion: true,
          child: const Shimmer(
            child: Row(
              spacing: 12,
              children: [
                Flexible(flex: 3, child: SkeletonBlock(180, radius: 16)),
                Expanded(child: SkeletonBlock(180, radius: 16)),
              ],
            ),
          ),
        );
      }
      if (snapshot.hasError) {
        return StatusView(
          message: failureMessage(context, snapshot.error),
          onRetry: () => setState(load),
        );
      }
      if (snapshot.requireData.items.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(context.l10n.noPhotos),
        );
      }
      return SizedBox(
        height: 180,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: snapshot.requireData.items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final photo = snapshot.requireData.items[index];
            return ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                ref.read(ownerRepositoryProvider).photoUrl(photo),
                width: 240,
                height: 180,
                fit: BoxFit.cover,
                semanticLabel: photo.altText,
                errorBuilder: (_, _, _) => SizedBox(
                  width: 240,
                  child: Center(child: Text(context.l10n.imageUnavailable)),
                ),
              ),
            );
          },
        ),
      );
    },
  );
}
