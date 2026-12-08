import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/design_asset.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'widgets/discovery_shell.dart';
import 'widgets/catalog_refresh.dart';
import '../../../core/design/shimmer.dart';
import 'widgets/search_field.dart';
import 'widgets/radius_slider.dart';
import 'widgets/paged_venue_list.dart';
import 'pagination_controller.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.previewState});

  /// Deep links for reviewing Figma loading, empty and failure states.
  final String? previewState;
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _text;
  Timer? _debounce;
  String? _preview;
  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: ref.read(queryProvider).text);
    _preview = widget.previewState;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      ref
          .read(queryProvider.notifier)
          .update(ref.read(queryProvider).copyWith(text: value));
      setState(() {
        _preview = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(queryProvider, (previous, next) {
      if (_text.text != next.text) {
        _text.value = TextEditingValue(
          text: next.text,
          selection: TextSelection.collapsed(offset: next.text.length),
        );
      }
    });
    final venues = ref.watch(searchFeedProvider);
    final preview = _preview;
    final showError =
        preview == 'error' ||
        (preview == null && venues.hasError && !venues.isLoading);
    final showEmpty =
        preview == 'empty' ||
        (preview == null &&
            !venues.isLoading &&
            venues.asData?.value.items.isEmpty == true);
    final location = ref.watch(locationProvider);
    final area = location.address?.areaLabel;
    return DiscoveryShell(
      child: Column(
        children: [
          PageHeading(
            'نتائج البحث',
            subtitle: preview == 'loading'
                ? 'نبحث لك عن أفضل الخيارات'
                : showEmpty
                ? 'لنبحث عن خيارات تناسبك'
                : showError
                ? null
                : ref.watch(locationPointProvider) == null
                ? 'الأماكن المتاحة'
                : '${area?.isNotEmpty == true ? area : 'موقعك الحالي'} · ضمن ${arabicNumber(ref.watch(queryProvider).radius)} كم',
          ),
          if (preview == 'loading')
            const Expanded(child: SearchLoading())
          else if (showEmpty || showError)
            Expanded(
              child: SearchMessage(
                error: showError,
                onPrimary: () {
                  setState(() => _preview = null);
                  if (showError) {
                    ref.invalidate(searchFeedProvider);
                  } else {
                    showFilters(context, ref);
                  }
                },
                onSecondary: () => showError
                    ? context.go('/')
                    : showLocationPicker(context, ref),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: VenueSearchField(
                controller: _text,
                onChanged: _search,
                onFilters: () => showFilters(context, ref),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      venues.hasValue
                          ? '${arabicNumber(venues.requireValue.total)} مكانًا يناسبك'
                          : 'نبحث عن الأماكن…',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/sort'),
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.soft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Row(
                      children: [
                        const DesignAsset('4_43_imgIconSortResults', size: 20),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ترتيب حسب',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.muted,
                              ),
                            ),
                            Text(
                              ref.watch(queryProvider).collection ==
                                      VenueCollection.mostVisited
                                  ? 'الأكثر زيارة'
                                  : ref.watch(queryProvider).sort.label,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        const DesignAsset('7_837_imgIconChevronLeft', size: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: CatalogRefresh(
                onRefresh: () => refreshCatalog(ref, () async {
                  ref.invalidate(searchFeedProvider);
                  await ref.read(searchFeedProvider.future);
                }),
                child: venues.when(
                  skipLoadingOnRefresh: false,
                  loading: () => const SearchLoading(),
                  error: (error, stack) => SearchMessage(
                    error: true,
                    onPrimary: () => ref.invalidate(searchFeedProvider),
                    onSecondary: () => context.go('/'),
                  ),
                  data: (feed) => feed.items.isEmpty
                      ? SearchMessage(
                          onPrimary: () => showFilters(context, ref),
                          onSecondary: () => showLocationPicker(context, ref),
                        )
                      : PagedVenueList(
                          key: ValueKey((
                            ref.watch(queryProvider),
                            ref.watch(locationPointProvider),
                          )),
                          feed: feed,
                          onLoadMore: ref
                              .read(searchFeedProvider.notifier)
                              .loadMore,
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SearchLoading extends StatelessWidget {
  const SearchLoading({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'جاري تحميل الأماكن',
    liveRegion: true,
    child: Shimmer(
      child: ExcludeSemantics(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: [
            _block(76),
            const SizedBox(height: 16),
            _block(164),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _block(22, width: 260),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _block(16, width: 190),
            ),
            const SizedBox(height: 16),
            _block(164),
            const SizedBox(height: 16),
            const Text(
              'نحمّل الخيارات الأقرب إليك…',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _block(double height, {double? width}) => Container(
    height: height,
    width: width,
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(20),
    ),
  );
}

class SearchMessage extends StatelessWidget {
  const SearchMessage({
    super.key,
    this.error = false,
    required this.onPrimary,
    required this.onSecondary,
  });
  final bool error;
  final VoidCallback onPrimary, onSecondary;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
    child: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 88,
                width: error ? 120 : 88,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (error)
                      const DesignAsset('6_454_imgSoftHalo', size: 88)
                    else
                      Container(
                        width: 88,
                        height: 88,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.paper,
                        ),
                      ),
                    DesignAsset(
                      error ? '6_454_imgIconGlobe' : '6_432_imgIconSearch',
                      size: 44,
                    ),
                    if (error)
                      Positioned(
                        right: 18,
                        bottom: 6,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.soft, width: 3),
                          ),
                          child: const Center(
                            child: DesignAsset('6_454_imgIconX', size: 16),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  error ? 'تعذّر تحميل الأماكن' : 'نوسّع الدائرة؟',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                error
                    ? 'تأكد من اتصالك بالإنترنت،\nثم حاول مرة أخرى.'
                    : 'لم نجد أماكن رياضية تطابق خياراتك.\nجرّب تخفيف التصفية أو تغيير الموقع.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.6,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onPrimary,
          child: Text(error ? 'إعادة المحاولة' : 'تعديل التصفية'),
        ),
        const SizedBox(height: 16),
        InformationRow(
          title: error ? 'العودة للاكتشاف' : 'تغيير الموقع',
          detail: error
              ? 'تصفح الأماكن من الصفحة الرئيسية'
              : 'ابحث في حي أو مدينة أخرى',
          onTap: onSecondary,
          center: true,
        ),
      ],
    ),
  );
}

Future<bool> showFilters(BuildContext context, WidgetRef ref) async {
  final current = ref.read(queryProvider);
  final result = await showModalBottomSheet<VenueQuery>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _FiltersSheet(
      query: current,
      categories: ref.read(categoriesProvider).asData?.value ?? [],
    ),
  );
  if (result != null) ref.read(queryProvider.notifier).update(result);
  return result != null;
}

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet({required this.query, required this.categories});
  final List<VenueCategory> categories;
  final VenueQuery query;
  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late VenueQuery query = widget.query.copyWith(
    radius: widget.query.radius.clamp(1.0, 30.0).toDouble(),
  );
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      24,
      24,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('تصفية البحث', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: query.category ?? 'الكل',
          decoration: const InputDecoration(labelText: 'الفئة'),
          items: [
            'الكل',
            ...widget.categories.map((e) => e.name),
          ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (value) => setState(
            () => query = query.copyWith(
              category: value,
              clearCategory: value == 'الكل',
            ),
          ),
        ),
        SwitchListTile(
          title: const Text('مفتوح الآن'),
          value: query.openNow,
          onChanged: (value) =>
              setState(() => query = query.copyWith(openNow: value)),
        ),
        RadiusSlider(
          value: query.radius,
          onChanged: (radius) =>
              setState(() => query = query.copyWith(radius: radius)),
        ),

        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(context, query),
          child: const Text('تطبيق التصفية'),
        ),
        TextButton(
          onPressed: () => setState(() => query = const VenueQuery()),
          child: const Text('إعادة تعيين'),
        ),
      ],
    ),
  );
}

Future<void> showLocationPicker(BuildContext context, WidgetRef ref) async {
  await context.push('/location');
}
