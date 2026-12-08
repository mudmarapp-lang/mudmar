import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/design_asset.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'widgets/discovery_shell.dart';
import 'widgets/catalog_refresh.dart';
import 'widgets/ai_sparkles.dart';
import 'widgets/search_field.dart';
import 'widgets/venue_card.dart';
import 'search_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venues = ref.watch(discoveryVenuesProvider);
    final categoryState = ref.watch(categoriesProvider);
    final categories = [
      const VenueCategory(id: '', name: 'الكل', slug: 'all'),
      ...?categoryState.asData?.value,
    ];
    return DiscoveryShell(
      child: CatalogRefresh(
        onRefresh: () => refreshCatalog(ref, () async {
          await Future.wait([
            ref.refresh(discoveryVenuesProvider.future),
            ref.refresh(categoriesProvider.future),
            if (ref.read(locationPointProvider) != null)
              ref.refresh(nearbyVenuesProvider.future),
          ]);
        }),
        child: venues.when(
          skipLoadingOnRefresh: false,
          loading: () => const SearchLoading(),
          error: (error, stack) => SearchMessage(
            error: true,
            onPrimary: () => ref.invalidate(discoveryVenuesProvider),
            onSecondary: () => ref.invalidate(discoveryVenuesProvider),
          ),
          data: (items) => ListView(
            key: const PageStorageKey('discovery-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            children: [
              SizedBox(
                height: 96,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'مضمار',
                      style: TextStyle(
                        fontFamily: 'ThmanyahSerifDisplay',
                        fontSize: 44,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: TextButton(
                          onPressed: ref.watch(locationProvider).loading
                              ? null
                              : () => showLocationPicker(context, ref),
                          child: Row(
                            children: [
                              const DesignAsset('4_6_imgIconMapPin', size: 21),
                              const SizedBox(width: 10),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'موقعك الحالي',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  Text(
                                    ref.watch(locationProvider).label,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              const DesignAsset(
                                '4_6_imgIconChevronLeft',
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              VenueSearchField(
                readOnly: true,
                onTap: () {
                  ref.read(queryProvider.notifier).update(const VenueQuery());
                  context.push('/search');
                },
                onFilters: () async {
                  final applied = await showFilters(context, ref);
                  if (applied && context.mounted) context.push('/search');
                },
              ),
              const SizedBox(height: 20),
              Text('اختر فئتك', style: Theme.of(context).textTheme.titleMedium),
              if (categoryState.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(categoriesProvider),
                  child: const Text('إعادة تحميل الفئات'),
                ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, index) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final label = category.name;
                    final asset = index == 0
                        ? '131_4795_imgCategoryIcon1'
                        : category.iconAsset;
                    return Material(
                      color: index == 0 ? AppColors.brand : Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(26),
                        onTap: () {
                          ref
                              .read(queryProvider.notifier)
                              .update(
                                VenueQuery(category: index == 0 ? null : label),
                              );
                          context.push('/search');
                        },
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            10,
                            8,
                            16,
                            8,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: index == 0
                                      ? AppColors.lime
                                      : AppColors.soft,
                                ),
                                child: Center(
                                  child: DesignAsset(asset, size: 24),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                label,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: index == 0
                                      ? Colors.white
                                      : AppColors.brand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              _AssistantBanner(
                onTap: () => showUpcomingSection(context, 'مساعد مضمار'),
              ),
              const SizedBox(height: 20),
              _VenueSection(
                title: 'أماكن تستحق التجربة',
                venues: items,
                onAll: () {
                  ref.read(queryProvider.notifier).update(const VenueQuery());
                  context.push('/search');
                },
              ),
              const SizedBox(height: 20),
              _MapBanner(onTap: () => showUpcomingSection(context, 'الخريطة')),
              const SizedBox(height: 20),
              const _NearbySection(),
              const SizedBox(height: 20),
              _VenueSection(
                title: 'الأكثر زيارة في مضمار',
                venues: items,
                onAll: () {
                  ref.read(queryProvider.notifier).update(const VenueQuery());
                  context.push('/search');
                },
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => context.push('/categories'),
                child: const Text('تصفح جميع الفئات'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VenueSection extends StatelessWidget {
  const _VenueSection({
    required this.title,
    required this.venues,
    required this.onAll,
  });
  final String title;
  final List<Venue> venues;
  final VoidCallback onAll;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton(
            onPressed: onAll,
            child: const Text(
              'عرض الكل',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 292,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: venues.length,
          separatorBuilder: (_, index) => const SizedBox(width: 12),
          itemBuilder: (context, index) =>
              VenueCard(venues[index], compact: true),
        ),
      ),
    ],
  );
}

class _AssistantBanner extends StatelessWidget {
  const _AssistantBanner({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.brand,
    borderRadius: BorderRadius.circular(24),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 140,
        child: Stack(
          children: [
            const Positioned(
              left: -42,
              top: -31,
              child: DesignAsset('46_2274_imgSoftLimeGlow', size: 190),
            ),
            const Positioned(left: 14, top: 30, child: AiSparkles()),
            const Positioned(
              left: 25,
              bottom: 13,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: Colors.white,
                child: DesignAsset('46_2274_imgIconChevronLeft', size: 14),
              ),
            ),
            const Positioned(
              right: 20,
              top: 34,
              left: 100,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'وين ودّك تلعب اليوم؟',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    'خلي مساعد مضمار الذكي يساعدك',
                    style: TextStyle(fontSize: 13, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MapBanner extends StatelessWidget {
  const _MapBanner({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.lime,
    borderRadius: BorderRadius.circular(24),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 154,
        child: Stack(
          children: [
            Positioned(
              left: -82,
              top: -41,
              child: Transform.rotate(
                angle: .244346,
                child: Container(
                  width: 204,
                  height: 254,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .7),
                      width: 4,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/design/4_16_imgDecorativeOversizedTiltedMap.png',
                        fit: BoxFit.cover,
                      ),
                      const Positioned(
                        left: 114,
                        top: 117,
                        child: DesignAsset('4_16_imgIconMapPin', size: 28),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0x08D6F279),
                      Color(0x1FD6F279),
                      AppColors.lime,
                      AppColors.lime,
                    ],
                    stops: [0, .18, .48, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 20,
              top: 20,
              left: 90,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'مكانك أقرب مما تتخيّل',
                    style: TextStyle(
                      fontSize: 21,
                      color: AppColors.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'اكتشف الأماكن حولك، واختر\nالمكان اللي يناسب يومك.',
                    style: TextStyle(fontSize: 13, color: AppColors.brand),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        'افتح الخريطة',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.brand,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 13),
                      const DesignAsset('4_16_imgIconChevronLeft', size: 16),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NearbySection extends ConsumerWidget {
  const _NearbySection();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(locationPointProvider) == null) {
      return InformationRow(
        title: 'اكتشف الأماكن القريبة منك',
        detail: 'اضغط لتحديد موقعك الحالي',
        onTap: () => showLocationPicker(context, ref),
      );
    }
    return ref
        .watch(nearbyVenuesProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const SizedBox(height: 292, child: SearchLoading()),
          error: (error, stack) => TextButton(
            onPressed: () => ref.invalidate(nearbyVenuesProvider),
            child: const Text('إعادة تحميل الأماكن القريبة'),
          ),
          data: (items) => items.isEmpty
              ? InformationRow(
                  title: 'لا توجد أماكن ضمن النطاق',
                  detail: 'غيّر نطاق البحث لعرض أماكن أبعد',
                  onTap: () => context.push('/nearby'),
                )
              : _VenueSection(
                  title: 'أماكن قريبة منك',
                  venues: items,
                  onAll: () => context.push('/nearby'),
                ),
        );
  }
}
