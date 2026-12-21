import '../../../core/design/shimmer.dart';
import '../../../l10n/localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/design_asset.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'pagination_controller.dart';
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
    final venues = ref.watch(discoveryFeedProvider);
    final categoryState = ref.watch(categoriesProvider);
    final categories = [
      VenueCategory(id: '', name: context.l10n.all, slug: 'all'),
      ...?categoryState.asData?.value,
    ];
    return DiscoveryShell(
      child: CatalogRefresh(
        onRefresh: () => refreshCatalog(ref, () async {
          await Future.wait([
            ref.refresh(discoveryFeedProvider.future),
            ref.refresh(categoriesProvider.future),
            ref.refresh(mostVisitedFeedProvider.future),
            if (ref.read(locationPointProvider) != null)
              ref.refresh(homeNearbyFeedProvider.future),
          ]);
        }),
        child: venues.when(
          skipLoadingOnRefresh: false,
          loading: () => const SearchLoading(),
          error: (error, stack) => SearchMessage(
            error: true,
            onPrimary: () => ref.invalidate(discoveryFeedProvider),
            onSecondary: () => ref.invalidate(discoveryFeedProvider),
          ),
          data: (items) => ListView(
            key: const PageStorageKey('discovery-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n.mudmar,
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
                              : () => openLocationMap(context, ref),
                          child: Row(
                            children: [
                              const DesignAsset('4_6_imgIconMapPin', size: 21),
                              const SizedBox(width: 10),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.yourCurrentLocation,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  Text(
                                    ref
                                        .watch(locationProvider)
                                        .label(context.l10n),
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
              Text(
                context.l10n.chooseYourCategory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (categoryState.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(categoriesProvider),
                  child: Text(context.l10n.reloadCategories),
                ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  key: const PageStorageKey('home-categories'),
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
                                VenueQuery(
                                  category: index == 0 ? null : category.slug,
                                ),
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
              _AssistantBanner(onTap: () => context.push('/ai')),
              const SizedBox(height: 20),
              if (items.items.isNotEmpty)
                _VenueSection(
                  scrollId: 'home-recommended',
                  title: context.l10n.placesWorthTrying,
                  feed: items,
                  onLoadMore: ref.read(discoveryFeedProvider.notifier).loadMore,
                  onAll: () {
                    ref
                        .read(queryProvider.notifier)
                        .update(
                          const VenueQuery(
                            collection: VenueCollection.recommended,
                            radius: homeVenueRadiusKm,
                          ),
                        );
                    context.push('/search');
                  },
                ),
              const SizedBox(height: 20),
              _MapBanner(onTap: () => context.go('/map')),
              const SizedBox(height: 20),
              const _NearbySection(),
              const SizedBox(height: 20),
              const _MostVisitedSection(),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => context.push('/categories'),
                child: Text(context.l10n.browseAllCategories),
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
    required this.scrollId,
    required this.title,
    required this.feed,
    required this.onLoadMore,
    required this.onAll,
  });
  final String scrollId;
  final String title;
  final VenueFeed feed;
  final Future<void> Function() onLoadMore;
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
            child: Text(
              context.l10n.viewAll,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 292,
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if ((notification is ScrollUpdateNotification ||
                    notification is OverscrollNotification) &&
                notification.depth == 0 &&
                notification.metrics.axis == Axis.horizontal &&
                notification.metrics.extentAfter < 400 &&
                feed.nextPage != null &&
                !feed.loadingMore &&
                feed.loadMoreError == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) unawaited(onLoadMore());
              });
            }
            return false;
          },
          child: ListView.separated(
            key: PageStorageKey(scrollId),
            scrollDirection: Axis.horizontal,
            itemCount: feed.items.length + (feed.nextPage == null ? 0 : 1),
            separatorBuilder: (_, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              if (index < feed.items.length) {
                return VenueCard(feed.items[index], compact: true);
              }
              return SizedBox(
                width: feed.loadingMore ? 260 : 80,
                child: Center(
                  child: feed.loadMoreError != null
                      ? TextButton(
                          onPressed: onLoadMore,
                          child: Text(context.l10n.tryAgain),
                        )
                      : feed.loadingMore
                      ? const Shimmer(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 14,
                            children: [
                              SkeletonBlock(164, radius: 20),
                              SkeletonBlock(18, width: 180),
                              SkeletonBlock(14, width: 125),
                              SkeletonBlock(18, width: 90),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}

class _MostVisitedSection extends ConsumerWidget {
  const _MostVisitedSection();
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(mostVisitedFeedProvider)
      .when(
        loading: () => const SizedBox(height: 292, child: SearchLoading()),
        error: (error, stack) => TextButton(
          onPressed: () => ref.invalidate(mostVisitedFeedProvider),
          child: Text(context.l10n.reloadMostVisitedPlaces),
        ),
        data: (items) => items.items.isEmpty
            ? const SizedBox.shrink()
            : _VenueSection(
                scrollId: 'home-most-visited',
                title: context.l10n.mostVisitedOnMudmar,
                feed: items,
                onLoadMore: ref.read(mostVisitedFeedProvider.notifier).loadMore,
                onAll: () {
                  ref
                      .read(queryProvider.notifier)
                      .update(
                        const VenueQuery(
                          collection: VenueCollection.mostVisited,
                          radius: homeVenueRadiusKm,
                        ),
                      );
                  context.push('/search');
                },
              ),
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
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 140),
        child: Stack(
          children: [
            const PositionedDirectional(end: -42, top: -31, child: AiGlow()),
            const PositionedDirectional(end: 14, top: 30, child: AiSparkles()),
            const PositionedDirectional(
              end: 25,
              bottom: 13,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: Colors.white,
                child: DesignAsset('46_2274_imgIconChevronLeft', size: 14),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 28, 100, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.aiBannerTitle,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    context.l10n.aiBannerSubtitle,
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
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 154),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -82,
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
                    begin: AlignmentDirectional.centerEnd,
                    end: AlignmentDirectional.centerStart,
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
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 90, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.yourNextPlaceIsCloserThanYou,
                    style: TextStyle(
                      fontSize: 21,
                      color: AppColors.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.discoverPlacesAroundYouAndChooseNthe,
                    style: TextStyle(fontSize: 13, color: AppColors.brand),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        context.l10n.openMap,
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
    void openNearby() {
      ref
          .read(nearbyQueryProvider.notifier)
          .update(const VenueQuery(radius: homeVenueRadiusKm));
      context.push('/nearby');
    }

    if (ref.watch(locationPointProvider) == null) {
      return InformationRow(
        title: context.l10n.discoverPlacesNearYou,
        detail: context.l10n.tapToSetYourCurrentLocation,
        onTap: () => openLocationMap(context, ref),
      );
    }
    return ref
        .watch(homeNearbyFeedProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const SizedBox(height: 292, child: SearchLoading()),
          error: (error, stack) => TextButton(
            onPressed: () => ref.invalidate(homeNearbyFeedProvider),
            child: Text(context.l10n.reloadNearbyPlaces),
          ),
          data: (items) => items.items.isEmpty
              ? InformationRow(
                  title: context.l10n.noPlacesWithinThisRadius,
                  detail: context.l10n.increaseYourSearchRadiusToSeeMore,
                  onTap: openNearby,
                )
              : _VenueSection(
                  scrollId: 'home-nearby',
                  title: context.l10n.placesNearYou,
                  feed: items,
                  onLoadMore: ref
                      .read(homeNearbyFeedProvider.notifier)
                      .loadMore,
                  onAll: openNearby,
                ),
        );
  }
}
