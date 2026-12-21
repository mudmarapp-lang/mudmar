import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';

class VenueFeed {
  const VenueFeed({
    required this.items,
    required this.total,
    this.nextPage,
    this.loadingMore = false,
    this.loadMoreError,
  });
  final List<Venue> items;
  final int total;
  final int? nextPage;
  final bool loadingMore;
  final Object? loadMoreError;
}

abstract class VenueFeedController extends AsyncNotifier<VenueFeed> {
  late VenueRepository _repository;
  late VenueQuery _query;
  int _generation = 0;
  Future<VenueFeed> firstPage(VenueQuery query) async {
    ++_generation;
    _repository = ref.watch(venueRepositoryProvider);
    _query = query;
    if (query.nearby && query.origin == null) {
      return const VenueFeed(items: [], total: 0);
    }
    final page = await _repository.searchPage(query);
    return VenueFeed(
      items: List.unmodifiable(page.items),
      total: page.total,
      nextPage: page.nextPage,
    );
  }

  Future<void> loadMore() async {
    if (state.isLoading) return;
    final current = state.asData?.value;
    if (current == null || current.loadingMore || current.nextPage == null) {
      return;
    }
    final generation = _generation;
    final query = _query;
    final repository = _repository;
    state = AsyncData(
      VenueFeed(
        items: current.items,
        total: current.total,
        nextPage: current.nextPage,
        loadingMore: true,
      ),
    );
    try {
      final page = await repository.searchPage(query, page: current.nextPage!);
      if (!ref.mounted || generation != _generation) return;
      final items = {for (final venue in current.items) venue.id: venue};
      for (final venue in page.items) {
        items[venue.id] = venue;
      }
      state = AsyncData(
        VenueFeed(
          items: List.unmodifiable(items.values),
          total: page.total,
          nextPage: page.nextPage,
        ),
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(
        VenueFeed(
          items: current.items,
          total: current.total,
          nextPage: current.nextPage,
          loadMoreError: error,
        ),
      );
    }
  }
}

final searchFeedProvider =
    AsyncNotifierProvider<SearchFeedController, VenueFeed>(
      SearchFeedController.new,
      retry: (count, error) => null,
    );

class SearchFeedController extends VenueFeedController {
  @override
  Future<VenueFeed> build() => firstPage(
    ref
        .watch(queryProvider)
        .copyWith(origin: ref.watch(locationPointProvider), nearby: true),
  );
}

final nearbyFeedProvider =
    AsyncNotifierProvider<NearbyFeedController, VenueFeed>(
      NearbyFeedController.new,
      retry: (count, error) => null,
    );

class NearbyFeedController extends VenueFeedController {
  @override
  Future<VenueFeed> build() => firstPage(
    ref
        .watch(nearbyQueryProvider)
        .copyWith(origin: ref.watch(locationPointProvider), nearby: true),
  );
}

final discoveryFeedProvider =
    AsyncNotifierProvider<DiscoveryFeedController, VenueFeed>(
      DiscoveryFeedController.new,
      retry: (count, error) => null,
    );

class DiscoveryFeedController extends VenueFeedController {
  @override
  Future<VenueFeed> build() => firstPage(
    VenueQuery(
      origin: ref.watch(locationPointProvider),
      collection: VenueCollection.recommended,
      nearby: true,
      radius: homeVenueRadiusKm,
    ),
  );
}

final mostVisitedFeedProvider =
    AsyncNotifierProvider<MostVisitedFeedController, VenueFeed>(
      MostVisitedFeedController.new,
      retry: (count, error) => null,
    );

class MostVisitedFeedController extends VenueFeedController {
  @override
  Future<VenueFeed> build() => firstPage(
    VenueQuery(
      origin: ref.watch(locationPointProvider),
      collection: VenueCollection.mostVisited,
      nearby: true,
      radius: homeVenueRadiusKm,
    ),
  );
}

final homeNearbyFeedProvider =
    AsyncNotifierProvider<HomeNearbyFeedController, VenueFeed>(
      HomeNearbyFeedController.new,
      retry: (count, error) => null,
    );

class HomeNearbyFeedController extends VenueFeedController {
  @override
  Future<VenueFeed> build() => firstPage(
    VenueQuery(
      origin: ref.watch(locationPointProvider),
      nearby: true,
      radius: defaultNearbyRadiusKm,
    ),
  );
}
