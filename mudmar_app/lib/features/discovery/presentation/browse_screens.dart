import '../../../l10n/localization.dart';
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
import 'widgets/paged_venue_list.dart';
import 'widgets/radius_slider.dart';
import 'widgets/empty_search.dart';
import 'pagination_controller.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => DiscoveryShell(
    child: Column(
      children: [
        PageHeading(
          context.l10n.chooseHowYouTrain,
          subtitle: context.l10n.browseByCategory,
        ),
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
                          child: Text(context.l10n.browsePlaces),
                        );
                      }
                      final category = categories[index];
                      return InformationRow(
                        title: category.name,
                        detail: category.description,
                        onTap: () {
                          ref
                              .read(queryProvider.notifier)
                              .update(VenueQuery(category: category.slug));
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
          PageHeading(
            context.l10n.nearestToYou,
            subtitle: context.l10n.sportsVenuesAroundYourLocation,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: _control(
                    context.l10n.nearMe,
                    '7_837_imgIconMapPin',
                    () => openLocationMap(context, ref),
                    selected: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _control(
                    context.l10n.km2(
                      (formatNumber(
                        query.radius,
                        context.l10n.localeName,
                      )).toString(),
                    ),
                    '7_837_imgIconMapPin',
                    () async {
                      final radius = await showRadiusPicker(
                        context,
                        query.radius,
                        maxRadius: maxNearbyRadiusKm,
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
                    context.l10n.openNow,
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
                ref.invalidate(nearbyFeedProvider);
                await ref.read(nearbyFeedProvider.future);
              }),
              child: ref
                  .watch(nearbyFeedProvider)
                  .when(
                    skipLoadingOnRefresh: false,
                    loading: () => const SearchLoading(),
                    error: (error, stack) => SearchMessage(
                      error: true,
                      onPrimary: () => ref.invalidate(nearbyFeedProvider),
                      onSecondary: () => context.go('/'),
                    ),
                    data: (feed) {
                      if (ref.watch(locationPointProvider) == null) {
                        return SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(24),
                          child: InformationRow(
                            title:
                                context.l10n.setYourLocationToSeeNearbyPlaces,
                            detail: ref
                                .watch(locationProvider)
                                .label(context.l10n),
                            onTap: () => openLocationMap(context, ref),
                          ),
                        );
                      }
                      final nearby = feed.items;
                      if (nearby.isEmpty) {
                        return _emptyNearby(context, ref, query);
                      }
                      return PagedVenueList(
                        key: ValueKey((
                          query,
                          ref.watch(locationPointProvider),
                        )),
                        feed: feed,
                        nearby: true,
                        onLoadMore: ref
                            .read(nearbyFeedProvider.notifier)
                            .loadMore,
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyNearby(BuildContext context, WidgetRef ref, VenueQuery query) {
    final l10n = context.l10n;
    final atLimit = query.radius >= maxNearbyRadiusKm;
    final distance = formatNumber(query.radius, l10n.localeName);
    void changeLocation() => openLocationMap(context, ref);
    return EmptySearch(
      title: query.openNow
          ? l10n.noNearbyOpenNow
          : atLimit
          ? l10n.tryAnotherArea
          : l10n.expandNearbyTitle,
      description: query.openNow
          ? l10n.noNearbyOpenWithinKm(distance)
          : l10n.noNearbyVenuesWithinKm(distance),
      primaryLabel: query.openNow
          ? l10n.showAllHours
          : atLimit
          ? l10n.changeLocation
          : l10n.expandNearbyToKm(
              formatNumber(maxNearbyRadiusKm, l10n.localeName),
            ),
      primaryIcon: query.openNow
          ? '7_837_imgIconClock'
          : atLimit
          ? '4_16_imgIconMapPin'
          : '6_432_imgIconSearch',
      onPrimary: () {
        if (query.openNow) {
          ref
              .read(nearbyQueryProvider.notifier)
              .update(query.copyWith(openNow: false));
        } else if (atLimit) {
          changeLocation();
        } else {
          ref
              .read(nearbyQueryProvider.notifier)
              .update(query.copyWith(radius: maxNearbyRadiusKm));
        }
      },
      secondaryLabel: atLimit && !query.openNow
          ? l10n.backToDiscover
          : l10n.changeLocation,
      secondaryIcon: atLimit && !query.openNow
          ? '4_37_imgIconHouse'
          : '4_16_imgIconMapPin',
      onSecondary: atLimit && !query.openNow
          ? () => context.go('/')
          : changeLocation,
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
        PageHeading(
          context.l10n.sortResults,
          subtitle: context.l10n.chooseHowPlacesAreOrdered,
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
                                  sort.label(context.l10n),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  sort.description(context.l10n),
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
                          ? context.l10n.findingYourLocation
                          : ref
                                    .watch(locationProvider)
                                    .failure
                                    ?.message(context.l10n) ??
                                context.l10n.setYourLocationToSortByDistance,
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
                                    .copyWith(
                                      sort: selected,
                                      collection:
                                          ref.read(queryProvider).collection ==
                                              VenueCollection.mostVisited
                                          ? VenueCollection.all
                                          : ref.read(queryProvider).collection,
                                    ),
                              );
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/search');
                          }
                        },
                  child: Text(context.l10n.applySorting),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
