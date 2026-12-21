import '../../../l10n/localization.dart';
import 'map_filters.dart';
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
            context.l10n.searchResults,
            subtitle: preview == 'loading'
                ? context.l10n.findingTheBestOptionsForYou
                : showEmpty
                ? context.l10n.letSFindOptionsThatSuitYou
                : showError
                ? null
                : ref.watch(locationPointProvider) == null
                ? context.l10n.availablePlaces
                : context.l10n.withinKm(
                    (area?.isNotEmpty == true
                            ? area
                            : context.l10n.yourCurrentLocation)
                        .toString(),
                    (formatNumber(
                      ref.watch(queryProvider).radius,
                      context.l10n.localeName,
                    )).toString(),
                  ),
          ),
          if (preview == 'loading')
            const Expanded(child: SearchLoading())
          else if (showError)
            Expanded(
              child: SearchMessage(
                error: true,
                onPrimary: () {
                  setState(() => _preview = null);
                  ref.invalidate(searchFeedProvider);
                },
                onSecondary: () => context.go('/'),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: VenueSearchField(
                controller: _text,
                onChanged: _search,
                onClear: () {
                  _debounce?.cancel();
                  _text.clear();
                  ref
                      .read(queryProvider.notifier)
                      .update(ref.read(queryProvider).copyWith(text: ''));
                  setState(() => _preview = null);
                },
                onFilters: () => showFilters(context, ref),
              ),
            ),
            if (showEmpty)
              Expanded(
                child: _EmptySearch(
                  onFilters: () {
                    FocusScope.of(context).unfocus();
                    setState(() => _preview = null);
                    showFilters(context, ref);
                  },
                  onLocation: () {
                    FocusScope.of(context).unfocus();
                    openLocationMap(context, ref);
                  },
                ),
              )
            else ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        venues.hasValue
                            ? context.l10n.searchResultCount(
                                venues.requireValue.total,
                              )
                            : context.l10n.searchingForPlaces,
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
                          const DesignAsset(
                            '4_43_imgIconSortResults',
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.sortBy,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              ),
                              Text(
                                ref.watch(queryProvider).collection ==
                                        VenueCollection.mostVisited
                                    ? context.l10n.mostVisited
                                    : ref
                                          .watch(queryProvider)
                                          .sort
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
                            '7_837_imgIconChevronLeft',
                            size: 12,
                          ),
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
                            onSecondary: () => openLocationMap(context, ref),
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
        ],
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({required this.onFilters, required this.onLocation});

  final VoidCallback onFilters;
  final VoidCallback onLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const DesignAsset('search_empty', width: 220, height: 143),
                const SizedBox(height: 20),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.l10n.widenYourSearch,
                    textAlign: TextAlign.center,
                    style: theme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.noSportsVenuesMatchYourChoicesNtry,
                  textAlign: TextAlign.center,
                  style: theme.bodyLarge?.copyWith(
                    color: AppColors.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: onFilters,
                  icon: const ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                    child: DesignAsset(
                      '23_1336_imgIconSlidersHorizontal',
                      size: 20,
                    ),
                  ),
                  label: Text(context.l10n.adjustFilters),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: onLocation,
                  icon: const DesignAsset('4_16_imgIconMapPin', size: 21),
                  label: Text(
                    context.l10n.changeLocation,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SearchLoading extends StatelessWidget {
  const SearchLoading({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.loadingPlaces,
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
            Text(
              context.l10n.loadingOptionsNearYou,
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
                      PositionedDirectional(
                        start: 18,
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
                  error
                      ? context.l10n.unableToLoadPlaces
                      : context.l10n.widenYourSearch,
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
                    ? context.l10n.checkYourInternetConnectionNthenTryAgain
                    : context.l10n.noSportsVenuesMatchYourChoicesNtry,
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
          child: Text(
            error ? context.l10n.tryAgain : context.l10n.adjustFilters,
          ),
        ),
        const SizedBox(height: 16),
        InformationRow(
          title: error
              ? context.l10n.backToDiscover
              : context.l10n.changeLocation,
          detail: error
              ? context.l10n.browsePlacesFromTheHomeScreen
              : context.l10n.searchAnotherNeighbourhoodOrCity,
          onTap: onSecondary,
          center: true,
        ),
      ],
    ),
  );
}

Future<bool> showFilters(BuildContext context, WidgetRef ref) =>
    showMapFilters(context, ref);

Future<void> openLocationMap(BuildContext context, WidgetRef ref) async {
  await context.push('/map');
}
