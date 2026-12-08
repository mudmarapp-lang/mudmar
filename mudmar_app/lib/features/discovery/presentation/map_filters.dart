import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/shimmer.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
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
        title: const Text('نطاق السعر'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: minimum,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'من · ر.س'),
                validator: (value) =>
                    number(value ?? '') == null ||
                        number(value!)! < 0 ||
                        number(value)! > 1000000
                    ? 'أدخل سعرًا صحيحًا'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: maximum,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'إلى · بلا حد'),
                validator: (value) => value!.trim().isEmpty
                    ? null
                    : number(value) == null ||
                          number(value)! < (number(minimum.text) ?? 0) ||
                          number(value)! > 1000000
                    ? 'أدخل حدًا أعلى صحيحًا'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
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
            child: const Text('تأكيد'),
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

  List<Widget> fullPageOptions() => [
    heading('التصفية'),
    heading('مدة الاشتراك'),
    choices([
      for (final entry in {
        30: 'شهر',
        90: '٣ أشهر',
        365: 'سنة',
        7: 'أسبوع',
        1: 'يوم',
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
    heading('السعر الشهري'),
    InformationRow(
      title:
          '${arabicNumber(filters.minPrice ?? 0)} — ${filters.maxPrice == null ? 'بلا حد' : arabicNumber(filters.maxPrice!)} ر.س',
      detail: 'الحد الأدنى — الحد الأعلى',
      onTap: editPrice,
    ),
    heading('القسم'),
    choices([
      for (final entry in <String?, String>{
        null: 'الكل',
        'men': 'للرجال فقط',
        'women': 'للنساء فقط',
        'both': 'للرجال والنساء',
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
    heading('التقييم'),
    choices([
      for (final value in <double?>[null, 4, 4.5])
        (
          value == null ? 'الكل' : '${arabicNumber(value)} وأكثر',
          filters.minRating == value,
          () => change(
            filters.copyWith(minRating: value, clearRating: value == null),
          ),
        ),
    ]),
    toggle(
      'مفتوح ٢٤ ساعة',
      filters.open24Hours,
      (value) => change(filters.copyWith(open24Hours: value)),
    ),
    const SizedBox(height: 16),
    if (widget.fixedRadius)
      const Text('نطاق البحث · ٧ كم')
    else
      InformationRow(
        title: 'نطاق البحث',
        detail: '${arabicNumber(draft.radius)} كم من موقعك المحدد',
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
                widget.fullPage ? 'خصّص بحثك' : 'تصفية',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () =>
                  setState(() => draft = const VenueQuery(radius: 10)),
              child: const Text('مسح الكل'),
            ),
            if (!widget.fullPage)
              IconButton(
                tooltip: 'عرض التصفية بصفحة كاملة',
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
              tooltip: 'إغلاق التصفية',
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
                  heading('الميزات والخدمات'),
                  ref
                      .watch(amenitiesProvider)
                      .when(
                        skipLoadingOnRefresh: false,
                        loading: () => const AmenityShimmer(),
                        error: (_, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('تعذّر تحميل الميزات والخدمات'),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(amenitiesProvider),
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                        data: (amenities) => amenities.isEmpty
                            ? const Text('لا توجد ميزات وخدمات متاحة حاليًا')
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
                  heading('جميع الأقسام'),
                  choices([
                    for (final entry in <String?, String>{
                      null: 'جميع الأقسام',
                      'men': 'للرجال فقط',
                      'women': 'للنساء فقط',
                      'both': 'للرجال والنساء',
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
                    'مفتوح الآن',
                    draft.openNow,
                    (value) =>
                        setState(() => draft = draft.copyWith(openNow: value)),
                  ),
                  heading('التقييم'),
                  choices([
                    for (final rating in <double?>[null, 3, 4, 4.5, 5])
                      (
                        rating == null ? 'الكل' : '${arabicNumber(rating)}+ ☆',
                        filters.minRating == rating,
                        () => change(
                          filters.copyWith(
                            minRating: rating,
                            clearRating: rating == null,
                          ),
                        ),
                      ),
                  ], columns: 5),
                  heading('نطاق السعر'),
                  RangeSlider(
                    values: RangeValues(
                      (filters.minPrice ?? 0).clamp(0, 5000).toDouble(),
                      (filters.maxPrice ?? 5000).clamp(0, 5000).toDouble(),
                    ),
                    min: 0,
                    max: 5000,
                    divisions: 100,
                    labels: RangeLabels(
                      arabicNumber(filters.minPrice ?? 0),
                      filters.maxPrice == null
                          ? 'بلا حد'
                          : arabicNumber(filters.maxPrice!),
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
                            'من · ${arabicNumber(filters.minPrice ?? 0)} ر.س',
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'إلى · ${filters.maxPrice == null ? 'بلا حد' : '${arabicNumber(filters.maxPrice!)} ر.س'}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  heading('مدة الاشتراك'),
                  choices([
                    for (final entry in {
                      1: 'يوم',
                      7: 'أسبوع',
                      30: 'شهر',
                      90: '٣ أشهر',
                      365: 'سنة',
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
                  heading('نطاق البحث'),
                  if (widget.fixedRadius)
                    const Text('٧ كم')
                  else
                    RadiusSlider(
                      value: draft.radius.clamp(1, 30).toDouble(),
                      onChanged: (value) =>
                          setState(() => draft = draft.copyWith(radius: value)),
                    ),
                  toggle(
                    'مفتوح ٢٤ ساعة',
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
            child: const Text('عرض النتائج'),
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
    label: 'جاري تحميل الميزات والخدمات',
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
