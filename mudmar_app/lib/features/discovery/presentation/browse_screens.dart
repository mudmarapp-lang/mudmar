import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/design_asset.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'search_screen.dart';
import 'widgets/discovery_shell.dart';
import 'widgets/catalog_refresh.dart';
import 'widgets/venue_card.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => DiscoveryShell(
    child: Column(
      children: [
        const PageHeading('اختر طريقتك للتمرين', subtitle: 'تصفح حسب الفئة'),
        Expanded(
          child: CatalogRefresh(
            onRefresh: () => refreshCatalog(ref, () async {
              ref.invalidate(categoriesProvider);
              await ref.read(categoriesProvider.future);
            }),
            child: ref
                .watch(categoriesProvider)
                .when(
                  skipLoadingOnRefresh: false,
                  loading: () => const SearchLoading(),
                  error: (error, stack) => SearchMessage(
                    error: true,
                    onPrimary: () => ref.invalidate(categoriesProvider),
                    onSecondary: () => context.go('/'),
                  ),
                  data: (categories) => ListView.separated(
                    key: const PageStorageKey('categories-list'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: categories.length + 1,
                    separatorBuilder: (_, index) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      if (index == categories.length) {
                        return FilledButton(
                          onPressed: () {
                            ref
                                .read(queryProvider.notifier)
                                .update(const VenueQuery());
                            context.push('/search');
                          },
                          child: const Text('استعرض الأماكن'),
                        );
                      }
                      final category = categories[index];
                      return InformationRow(
                        title: category.name,
                        detail: 'استعرض الأماكن المتاحة',
                        onTap: () {
                          ref
                              .read(queryProvider.notifier)
                              .update(VenueQuery(category: category.name));
                          context.push('/search');
                        },
                      );
                    },
                  ),
                ),
          ),
        ),
      ],
    ),
  );
}

class NearbyScreen extends ConsumerWidget {
  const NearbyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(nearbyQueryProvider);
    return DiscoveryShell(
      child: Column(
        children: [
          const PageHeading('الأقرب إليك', subtitle: 'أماكن رياضية حول موقعك'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: _control(
                    'بالقرب مني',
                    '7_837_imgIconMapPin',
                    () => showLocationPicker(context, ref),
                    selected: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _control(
                    '${arabicNumber(query.radius)} كم',
                    '7_837_imgIconMapPin',
                    () async {
                      final radius = await showModalBottomSheet<double>(
                        context: context,
                        builder: (context) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final value in [
                                2.0,
                                5.0,
                                10.0,
                                25.0,
                                50.0,
                                100.0,
                                200.0,
                              ])
                                ListTile(
                                  title: Text('${arabicNumber(value)} كم'),
                                  onTap: () => Navigator.pop(context, value),
                                ),
                            ],
                          ),
                        ),
                      );
                      if (radius != null) {
                        ref
                            .read(nearbyQueryProvider.notifier)
                            .update(query.copyWith(radius: radius));
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _control(
                    'مفتوح الآن',
                    '7_837_imgIconClock',
                    () => ref
                        .read(nearbyQueryProvider.notifier)
                        .update(query.copyWith(openNow: !query.openNow)),
                    selected: query.openNow,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: CatalogRefresh(
              onRefresh: () => refreshCatalog(ref, () async {
                ref.invalidate(nearbyVenuesProvider);
                await ref.read(nearbyVenuesProvider.future);
              }),
              child: ref
                  .watch(nearbyVenuesProvider)
                  .when(
                    skipLoadingOnRefresh: false,
                    loading: () => const SearchLoading(),
                    error: (error, stack) => SearchMessage(
                      error: true,
                      onPrimary: () => ref.invalidate(nearbyVenuesProvider),
                      onSecondary: () => context.go('/'),
                    ),
                    data: (items) {
                      if (ref.watch(locationPointProvider) == null) {
                        return SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(24),
                          child: InformationRow(
                            title: 'حدد موقعك لعرض الأماكن القريبة',
                            detail: ref.watch(locationProvider).label,
                            onTap: () => showLocationPicker(context, ref),
                          ),
                        );
                      }
                      final nearby = items;
                      return nearby.isEmpty
                          ? SearchMessage(
                              onPrimary: () => ref
                                  .read(nearbyQueryProvider.notifier)
                                  .update(const VenueQuery()),
                              onSecondary: () =>
                                  showLocationPicker(context, ref),
                            )
                          : ListView.separated(
                              key: const PageStorageKey('nearby-list'),
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                              itemCount: nearby.length,
                              separatorBuilder: (_, index) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (context, index) =>
                                  VenueCard(nearby[index], nearby: true),
                            );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _control(
    String label,
    String asset,
    VoidCallback onTap, {
    bool selected = false,
  }) => Material(
    color: selected ? AppColors.brand : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DesignAsset(
              selected && asset == '7_837_imgIconMapPin'
                  ? '4_37_imgIconMapPinInverse'
                  : asset,
              size: 18,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.brand,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SortScreen extends ConsumerStatefulWidget {
  const SortScreen({super.key});
  @override
  ConsumerState<SortScreen> createState() => _SortScreenState();
}

class _SortScreenState extends ConsumerState<SortScreen> {
  late VenueSort selected = ref.read(queryProvider).sort;
  @override
  Widget build(BuildContext context) => DiscoveryShell(
    navigation: false,
    child: Column(
      children: [
        const PageHeading(
          'ترتيب النتائج',
          subtitle: 'اختر كيف تحب أن تظهر الأماكن',
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            itemCount: VenueSort.values.length,
            separatorBuilder: (_, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final sort = VenueSort.values[index];
              final active = selected == sort;
              return Semantics(
                checked: active,
                inMutuallyExclusiveGroup: true,
                child: Material(
                  color: active ? AppColors.soft : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: active ? AppColors.brand : AppColors.line,
                      width: active ? 1.5 : 1,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      setState(() => selected = sort);
                      if (sort == VenueSort.distance &&
                          ref.read(locationPointProvider) == null) {
                        ref.read(locationProvider.notifier).locate();
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 88),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sort.label,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  sort.description,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DesignAsset(
                            active
                                ? '6_491_imgRadioSelected'
                                : '6_491_imgSortUnselected',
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
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected == VenueSort.distance &&
                    ref.watch(locationPointProvider) == null)
                  TextButton(
                    onPressed: ref.watch(locationProvider).loading
                        ? null
                        : () => ref.read(locationProvider.notifier).locate(),
                    child: Text(
                      ref.watch(locationProvider).loading
                          ? 'جاري تحديد موقعك…'
                          : ref.watch(locationProvider).failure?.message ??
                                'حدد موقعك لترتيب الأماكن حسب القرب',
                    ),
                  ),
                FilledButton(
                  onPressed:
                      selected == VenueSort.distance &&
                          ref.watch(locationPointProvider) == null
                      ? null
                      : () {
                          ref
                              .read(queryProvider.notifier)
                              .update(
                                ref
                                    .read(queryProvider)
                                    .copyWith(sort: selected),
                              );
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/search');
                          }
                        },
                  child: const Text('تطبيق الترتيب'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
