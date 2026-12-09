import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/location/location_service.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'pagination_controller.dart';

const mapRadiusKm = 5.0;
final mapRadiusProvider =
    NotifierProvider.autoDispose<MapRadiusController, double>(
      MapRadiusController.new,
    );

class MapRadiusController extends Notifier<double> {
  @override
  double build() => mapRadiusKm;

  void update(double radius) => state = radius.clamp(1.0, 10.0).toDouble();
}

final mapCenterProvider =
    NotifierProvider.autoDispose<MapCenterController, GeoPoint?>(
      MapCenterController.new,
    );

class MapCenterController extends Notifier<GeoPoint?> {
  @override
  GeoPoint? build() => null;
  void move(GeoPoint point) {
    if (state?.latitude == point.latitude &&
        state?.longitude == point.longitude) {
      return;
    }
    state = point;
  }
}

final mapSelectionProvider =
    NotifierProvider.autoDispose<MapSelectionController, String?>(
      MapSelectionController.new,
    );

class MapSelectionController extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(mapCenterProvider);
    ref.watch(mapRadiusProvider);
    ref.watch(queryProvider);
    return null;
  }

  void select(String? id) => state = id;
}

final mapFeedProvider =
    AsyncNotifierProvider.autoDispose<MapFeedController, VenueFeed>(
      MapFeedController.new,
      retry: (_, _) => null,
    );

/// The map loads every result in its selected radius, using bounded API pages.
class MapFeedController extends AsyncNotifier<VenueFeed> {
  int _generation = 0;
  late VenueQuery _query;
  late VenueRepository _repository;
  @override
  Future<VenueFeed> build() async {
    final generation = ++_generation;
    final center = ref.watch(mapCenterProvider);
    final filters = ref.watch(queryProvider);
    _repository = ref.watch(venueRepositoryProvider);
    _query = VenueQuery(
      origin: center,
      nearby: true,
      radius: ref.watch(mapRadiusProvider),
      filters: filters.filters,
      openNow: filters.openNow,
    );
    if (center == null) return const VenueFeed(items: [], total: 0);
    return _load(_repository, _query, generation);
  }

  Future<VenueFeed> _load(
    VenueRepository repository,
    VenueQuery query,
    int generation, {
    int page = 1,
    List<Venue> previous = const [],
    int total = 0,
  }) async {
    final items = {for (final place in previous) place.id: place};
    int? next = page;
    while (next != null && ref.mounted && generation == _generation) {
      try {
        final result = await repository.searchPage(
          query,
          page: next,
          perPage: 50,
        );
        if (!ref.mounted || generation != _generation) break;
        for (final place in result.items) {
          items[place.id] = place;
        }
        total = result.total;
        if (result.nextPage != null && result.nextPage! <= next) {
          throw StateError('Map pagination must move forward');
        }
        next = result.nextPage;
      } catch (error) {
        if (items.isEmpty) rethrow;
        return VenueFeed(
          items: List.unmodifiable(items.values),
          total: total,
          nextPage: next,
          loadMoreError: error,
        );
      }
    }
    return VenueFeed(items: List.unmodifiable(items.values), total: total);
  }

  Future<void> retryRemaining() async {
    final current = state.asData?.value;
    if (current == null || current.loadingMore || current.nextPage == null) {
      return;
    }
    final generation = _generation;
    state = AsyncData(
      VenueFeed(
        items: current.items,
        total: current.total,
        nextPage: current.nextPage,
        loadingMore: true,
      ),
    );
    final result = await _load(
      _repository,
      _query,
      generation,
      page: current.nextPage!,
      previous: current.items,
      total: current.total,
    );
    if (ref.mounted && generation == _generation) state = AsyncData(result);
  }
}
