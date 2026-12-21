import '../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/shimmer.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'map_controller.dart';
import 'widgets/radius_slider.dart';
import 'widgets/discovery_shell.dart';

Future<bool> showMapFilters(
  BuildContext context,
  WidgetRef ref, {
  bool fixedRadius = false,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final result = await showModalBottomSheet<VenueQuery>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: .94,
      child: MapFiltersEditor(
        initial: ref.read(queryProvider),
        fixedRadius: fixedRadius,
      ),
    ),
  );
  if (result == null) return false;
  ref.read(queryProvider.notifier).update(result);
  return true;
}

class MapFiltersScreen extends ConsumerWidget {
  const MapFiltersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      child: MapFiltersEditor(initial: ref.read(queryProvider), fullPage: true),
    ),
  );
}

class MapFiltersEditor extends ConsumerStatefulWidget {
  const MapFiltersEditor({
    super.key,
    required this.initial,
    this.fullPage = false,
    this.fixedRadius = false,
  });
  final VenueQuery initial;
  final bool fullPage;
  final bool fixedRadius;
  @override
  ConsumerState<MapFiltersEditor> createState() => _MapFiltersEditorState();
}

class _MapFiltersEditorState extends ConsumerState<MapFiltersEditor> {
  late VenueQuery draft = widget.initial;
  VenueFilters get filters => draft.filters;
  void change(VenueFilters value) =>
      setState(() => draft = draft.copyWith(filters: value));
  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  );
  Widget choices(
    List<(String, bool, VoidCallback)> options, {
    int columns = 3,
  }) => LayoutBuilder(
    builder: (_, constraints) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          SizedBox(
            width: (constraints.maxWidth - (columns - 1) * 8) / columns,
            child: Semantics(
              selected: option.$2,
              button: true,
              child: Material(
                color: option.$2 ? AppColors.brand : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: AppColors.line),
                ),
                child: InkWell(
                  onTap: option.$3,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 8,
                    ),
                    child: Text(
                      option.$1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: option.$2 ? Colors.white : AppColors.brand,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
  Widget toggle(String title, bool value, ValueChanged<bool> onChanged) =>
      Container(
        margin: const EdgeInsets.only(top: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: SwitchListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            value: value,
            onChanged: onChanged,
          ),
        ),
      );

  Future<void> editPrice() async {
    final minimum = TextEditingController(text: '${filters.minPrice ?? 0}');
    final maximum = TextEditingController(
      text: filters.maxPrice?.toString() ?? '',
    );
    final form = GlobalKey<FormState>();
    int? number(String value) {
      const digits = '٠١٢٣٤٥٦٧٨٩';
      for (var i = 0; i < digits.length; i++) {
        value = value.replaceAll(digits[i], '$i');
      }
      return int.tryParse(value.trim());
    }

    final result = await showDialog<(int, int?)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.priceRange),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: minimum,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: context.l10n.fromSar),
                validator: (value) =>
                    number(value ?? '') == null ||
                        number(value!)! < 0 ||
                        number(value)! > 1000000
                    ? context.l10n.enterAValidPrice
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: maximum,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: context.l10n.toNoLimit),
                validator: (value) => value!.trim().isEmpty
                    ? null
                    : number(value) == null ||
                          number(value)! < (number(minimum.text) ?? 0) ||
                          number(value)! > 1000000
                    ? context.l10n.enterAValidMaximumPrice
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, (
                  number(minimum.text)!,
                  number(maximum.text),
                ));
              }
            },
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
    if (mounted && result != null) {
      change(
        VenueFilters(
          amenities: filters.amenities,
          section: filters.section,
          minRating: filters.minRating,
          minPrice: result.$1,
          maxPrice: result.$2,
          durationDays: filters.durationDays,
          open24Hours: filters.open24Hours,
        ),
      );
    }
    // Dialog route transitions finish before its text controllers are released.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    minimum.dispose();
    maximum.dispose();
  }

  List<Widget> categoryOptions() => [
    heading(context.l10n.browseByCategory),
    ref
        .watch(categoriesProvider)
        .when(
          loading: () => const AmenityShimmer(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(categoriesProvider),
            child: Text(context.l10n.reloadCategories),
          ),
          data: (categories) => choices([
            (
              context.l10n.all,
              draft.category == null,
              () => setState(() => draft = draft.copyWith(clearCategory: true)),
            ),
            for (final category in categories)
              (
                category.name,
                {
                  category.id,
                  category.slug,
                  category.name,
                }.contains(draft.category),
                () => setState(
                  () => draft = draft.copyWith(category: category.id),
                ),
              ),
          ], columns: 2),
        ),
  ];

  List<Widget> fullPageOptions() => [
    ...categoryOptions(),
    heading(context.l10n.filters),
    heading(context.l10n.membershipDuration),
    choices([
      for (final entry in {
        30: context.l10n.month,
        90: context.l10n.months,
        365: context.l10n.year,
        7: context.l10n.week,
        1: context.l10n.day,
      }.entries)
        (
          entry.value,
          filters.durationDays == entry.key,
          () => change(
            filters.copyWith(
              durationDays: entry.key,
              clearDuration: filters.durationDays == entry.key,
            ),
          ),
        ),
    ]),
    heading(context.l10n.monthlyPrice),
    InformationRow(
      title: context.l10n.sar3(
        (formatNumber(
          filters.minPrice ?? 0,
          context.l10n.localeName,
        )).toString(),
        (filters.maxPrice == null
                ? context.l10n.noLimit
                : formatNumber(filters.maxPrice!, context.l10n.localeName))
            .toString(),
      ),
      detail: context.l10n.minimumMaximum,
      onTap: editPrice,
    ),
    heading(context.l10n.section),
    choices([
      for (final entry in <String?, String>{
        null: context.l10n.all,
        'men': context.l10n.menOnly,
        'women': context.l10n.womenOnly,
        'both': context.l10n.menAndWomen,
      }.entries)
        (
          entry.value,
          filters.section == entry.key,
          () => change(
            filters.copyWith(
              section: entry.key,
              clearSection: entry.key == null,
            ),
          ),
        ),
    ], columns: 2),
    heading(context.l10n.rating),
    choices([
      for (final value in <double?>[null, 4, 4.5])
        (
          value == null
              ? context.l10n.all
              : context.l10n.andAbove(
                  (formatNumber(value, context.l10n.localeName)).toString(),
                ),
          filters.minRating == value,
          () => change(
            filters.copyWith(minRating: value, clearRating: value == null),
          ),
        ),
    ]),
    toggle(
      context.l10n.openHours,
      filters.open24Hours,
      (value) => change(filters.copyWith(open24Hours: value)),
    ),
    const SizedBox(height: 16),
    if (widget.fixedRadius)
      Text(
        context.l10n.km2(
          formatNumber(ref.watch(mapRadiusProvider), context.l10n.localeName),
        ),
      )
    else
      InformationRow(
        title: context.l10n.searchRadius,
        detail: context.l10n.kmFromYourSelectedLocation(
          (formatNumber(draft.radius, context.l10n.localeName)).toString(),
        ),
        onTap: () async {
          final value = await showRadiusPicker(context, draft.radius);
          if (mounted && value != null) {
            setState(() => draft = draft.copyWith(radius: value));
          }
        },
      ),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (!widget.fullPage)
        Container(
          width: 42,
          height: 4,
          margin: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            color: AppColors.line,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 24, 0),
        child: Row(
          children: [
            Expanded(
              child: Text(
                widget.fullPage
                    ? context.l10n.refineYourSearch
                    : context.l10n.filter,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () =>
                  setState(() => draft = const VenueQuery(radius: 10)),
              child: Text(context.l10n.clearAll),
            ),
            if (!widget.fullPage)
              IconButton(
                tooltip: context.l10n.showFiltersInFullScreen,
                icon: const Icon(Icons.open_in_full, size: 18),
                onPressed: () async {
                  final result = await Navigator.of(context).push<VenueQuery>(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        body: SafeArea(
                          child: MapFiltersEditor(
                            initial: draft,
                            fullPage: true,
                            fixedRadius: widget.fixedRadius,
                          ),
                        ),
                      ),
                    ),
                  );
                  if (context.mounted && result != null) {
                    Navigator.of(context).pop(result);
                  }
                },
              ),
            IconButton(
              tooltip: context.l10n.closeFilters,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/map'),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          children: widget.fullPage
              ? fullPageOptions()
              : [
                  ...categoryOptions(),
                  heading(context.l10n.amenitiesAndServices),
                  ref
                      .watch(amenitiesProvider)
                      .when(
                        skipLoadingOnRefresh: false,
                        loading: () => const AmenityShimmer(),
                        error: (_, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.l10n.unableToLoadAmenitiesAndServices),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(amenitiesProvider),
                              child: Text(context.l10n.tryAgain),
                            ),
                          ],
                        ),
                        data: (amenities) => amenities.isEmpty
                            ? Text(context.l10n.noAmenitiesOrServicesAvailable)
                            : choices([
                                for (final amenity in amenities)
                                  (
                                    amenity.name,
                                    filters.amenities.contains(amenity.slug),
                                    () {
                                      final values = {...filters.amenities};
                                      values.contains(amenity.slug)
                                          ? values.remove(amenity.slug)
                                          : values.add(amenity.slug);
                                      change(
                                        filters.copyWith(amenities: values),
                                      );
                                    },
                                  ),
                              ]),
                      ),
                  heading(context.l10n.allSections),
                  choices([
                    for (final entry in <String?, String>{
                      null: context.l10n.allSections,
                      'men': context.l10n.menOnly,
                      'women': context.l10n.womenOnly,
                      'both': context.l10n.menAndWomen,
                    }.entries)
                      (
                        entry.value,
                        filters.section == entry.key,
                        () => change(
                          filters.copyWith(
                            section: entry.key,
                            clearSection: entry.key == null,
                          ),
                        ),
                      ),
                  ], columns: 2),
                  toggle(
                    context.l10n.openNow,
                    draft.openNow,
                    (value) =>
                        setState(() => draft = draft.copyWith(openNow: value)),
                  ),
                  heading(context.l10n.rating),
                  choices([
                    for (final rating in <double?>[null, 3, 4, 4.5, 5])
                      (
                        rating == null
                            ? context.l10n.all
                            : '${formatNumber(rating, context.l10n.localeName)}+ ☆',
                        filters.minRating == rating,
                        () => change(
                          filters.copyWith(
                            minRating: rating,
                            clearRating: rating == null,
                          ),
                        ),
                      ),
                  ], columns: 5),
                  heading(context.l10n.priceRange),
                  RangeSlider(
                    values: RangeValues(
                      (filters.minPrice ?? 0).clamp(0, 5000).toDouble(),
                      (filters.maxPrice ?? 5000).clamp(0, 5000).toDouble(),
                    ),
                    min: 0,
                    max: 5000,
                    divisions: 100,
                    labels: RangeLabels(
                      formatNumber(
                        filters.minPrice ?? 0,
                        context.l10n.localeName,
                      ),
                      filters.maxPrice == null
                          ? context.l10n.noLimit
                          : formatNumber(
                              filters.maxPrice!,
                              context.l10n.localeName,
                            ),
                    ),
                    onChanged: (value) => change(
                      VenueFilters(
                        amenities: filters.amenities,
                        section: filters.section,
                        minRating: filters.minRating,
                        minPrice: value.start.round(),
                        maxPrice: value.end == 5000 ? null : value.end.round(),
                        durationDays: filters.durationDays,
                        open24Hours: filters.open24Hours,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: editPrice,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.fromSar2(
                              (formatNumber(
                                filters.minPrice ?? 0,
                                context.l10n.localeName,
                              )).toString(),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            context.l10n.to(
                              (filters.maxPrice == null
                                      ? context.l10n.noLimit
                                      : context.l10n.sar2(
                                          (formatNumber(
                                            filters.maxPrice!,
                                            context.l10n.localeName,
                                          )).toString(),
                                        ))
                                  .toString(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  heading(context.l10n.membershipDuration),
                  choices([
                    for (final entry in {
                      1: context.l10n.day,
                      7: context.l10n.week,
                      30: context.l10n.month,
                      90: context.l10n.months,
                      365: context.l10n.year,
                    }.entries)
                      (
                        entry.value,
                        filters.durationDays == entry.key,
                        () => change(
                          filters.copyWith(
                            durationDays: entry.key,
                            clearDuration: filters.durationDays == entry.key,
                          ),
                        ),
                      ),
                  ], columns: 5),
                  heading(context.l10n.searchRadius),
                  if (widget.fixedRadius)
                    Text(
                      context.l10n.km2(
                        formatNumber(
                          ref.watch(mapRadiusProvider),
                          context.l10n.localeName,
                        ),
                      ),
                    )
                  else
                    RadiusSlider(
                      value: draft.radius.clamp(1, 30).toDouble(),
                      onChanged: (value) =>
                          setState(() => draft = draft.copyWith(radius: value)),
                    ),
                  toggle(
                    context.l10n.openHours,
                    filters.open24Hours,
                    (value) => change(filters.copyWith(open24Hours: value)),
                  ),
                ],
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton(
            onPressed: () {
              if (widget.fullPage) {
                ref.read(queryProvider.notifier).update(draft);
              }
              context.canPop() ? context.pop(draft) : context.go('/map');
            },
            child: Text(context.l10n.showResults),
          ),
        ),
      ),
    ],
  );
}

class AmenityShimmer extends StatelessWidget {
  const AmenityShimmer({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.loadingAmenitiesAndServices,
    child: Shimmer(
      child: LayoutBuilder(
        builder: (_, constraints) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            18,
            (_) => Container(
              width: (constraints.maxWidth - 16) / 3,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
