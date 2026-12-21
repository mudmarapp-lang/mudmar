import '../../../l10n/localization.dart';
import '../../auth/auth_controller.dart';
import '../../favorites/favorite_controller.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../../core/network/api_config.dart';
import '../data/api_venue_repository.dart';
import '../domain/venue.dart';
import '../../../core/location/location_service.dart';
import '../../../core/location/address_service.dart';
import '../../../core/location/place_search_service.dart';
import '../../../core/location/location_cache.dart';

final venueRepositoryProvider = Provider<VenueRepository>((ref) {
  ref.watch(authProvider);
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiVenueRepository(
    client: client,
    baseUrl: ApiConfig.baseUrl,
    localizations: ref.watch(appLocalizationsProvider),
    getToken: () async => (await ref.read(authProvider.future))?.token,
    onFavorites: (token, values) {
      if (ref.mounted) {
        ref.read(catalogFavoritesProvider.notifier).merge(token, values);
      }
    },
    onResponse: kDebugMode
        ? (path, status) => debugPrint('Catalog API $path → $status')
        : null,
  );
});
final amenitiesProvider = FutureProvider.autoDispose<List<VenueAmenity>>(
  (ref) => ref.watch(venueRepositoryProvider).amenities(),
  retry: (_, _) => null,
);
final categoriesProvider = FutureProvider<List<VenueCategory>>(
  (ref) => ref.watch(venueRepositoryProvider).categories(),
  retry: (count, error) => null,
);
final queryProvider = NotifierProvider<VenueQueryController, VenueQuery>(
  VenueQueryController.new,
);
final nearbyQueryProvider = NotifierProvider<NearbyQueryController, VenueQuery>(
  NearbyQueryController.new,
);
final venuesProvider = FutureProvider<List<Venue>>(
  (ref) => ref
      .watch(venueRepositoryProvider)
      .search(
        ref
            .watch(queryProvider)
            .copyWith(origin: ref.watch(locationPointProvider), nearby: true),
      ),
  retry: (count, error) => null,
);
final discoveryVenuesProvider = FutureProvider<List<Venue>>(
  (ref) => ref
      .watch(venueRepositoryProvider)
      .search(
        VenueQuery(
          origin: ref.watch(locationPointProvider),
          collection: VenueCollection.recommended,
          nearby: true,
          radius: homeVenueRadiusKm,
        ),
      ),
  retry: (count, error) => null,
);
final mostVisitedVenuesProvider = FutureProvider<List<Venue>>(
  (ref) => ref
      .watch(venueRepositoryProvider)
      .search(
        VenueQuery(
          origin: ref.watch(locationPointProvider),
          collection: VenueCollection.mostVisited,
          nearby: true,
          radius: homeVenueRadiusKm,
        ),
      ),
  retry: (count, error) => null,
);
final nearbyVenuesProvider = FutureProvider<List<Venue>>((ref) {
  final origin = ref.watch(locationPointProvider);
  if (origin == null) return Future.value(<Venue>[]);
  return ref
      .watch(venueRepositoryProvider)
      .search(
        ref.watch(nearbyQueryProvider).copyWith(origin: origin, nearby: true),
      );
}, retry: (count, error) => null);
final addressServiceProvider = Provider<AddressService>(
  (ref) => NativeAddressService(locale: ref.watch(localeProvider)),
);
final placeSearchServiceProvider = Provider<PlaceSearchService>(
  (ref) => NativePlaceSearchService(
    languageCode: ref.watch(localeProvider).languageCode,
  ),
);
final locationServiceProvider = Provider<LocationService>(
  (ref) => GpsLocationService(),
);
final locationCacheProvider = Provider<LocationCache>((ref) => LocationCache());
final locationProvider = NotifierProvider<LocationController, LocationState>(
  LocationController.new,
);
final locationPointProvider = Provider<GeoPoint?>(
  (ref) => ref.watch(locationProvider).point,
);

class LocationState {
  const LocationState({
    this.point,
    this.address,
    this.loading = false,
    this.failure,
  });
  final AreaAddress? address;
  final GeoPoint? point;
  final bool loading;
  final LocationFailure? failure;
  String label(AppLocalizations l10n) => loading && point == null
      ? l10n.findingYourLocation
      : point == null
      ? l10n.setYourCurrentLocation
      : address?.areaLabel.isNotEmpty == true
      ? address!.areaLabel
      : l10n.areaNameUnavailable;
}

class VenueQueryController extends Notifier<VenueQuery> {
  @override
  VenueQuery build() => const VenueQuery();
  void update(VenueQuery query) => state = query;
}

class NearbyQueryController extends VenueQueryController {
  @override
  VenueQuery build() => const VenueQuery(radius: defaultNearbyRadiusKm);

  @override
  void update(VenueQuery query) {
    final radius = query.radius.clamp(1.0, maxNearbyRadiusKm).toDouble();
    super.update(query.copyWith(radius: radius));
  }
}

class LocationController extends Notifier<LocationState> {
  int _request = 0;
  bool _hasSelection = false;
  @override
  LocationState build() {
    final cached = ref.read(locationCacheProvider).lastKnown;
    _hasSelection = ref.read(locationCacheProvider).isSelected;
    return LocationState(point: cached?.point, address: cached?.address);
  }

  void selectLocation(ResolvedLocation selection) {
    ++_request;
    _hasSelection = true;
    state = LocationState(point: selection.point, address: selection.address);
    _cache(selection.point, selection.address);
  }

  void _cache(GeoPoint point, AreaAddress? address) {
    unawaited(
      ref
          .read(locationCacheProvider)
          .save(
            ResolvedLocation(point, address ?? const AreaAddress()),
            selected: _hasSelection,
          )
          .catchError((Object _) {}),
    );
  }

  Future<void> locate({bool preserveSelection = false}) async {
    if (state.loading ||
        (preserveSelection &&
            (_hasSelection || ref.read(locationCacheProvider).isFresh))) {
      return;
    }
    final request = ++_request;
    final previous = state.point;
    final previousAddress = state.address;
    state = LocationState(
      point: previous,
      address: previousAddress,
      loading: true,
    );
    try {
      final point = await ref.read(locationServiceProvider).current();
      if (!ref.mounted || request != _request) return;
      _hasSelection = false;
      // Publish coordinates immediately; reverse geocoding must not delay distances.
      state = LocationState(
        point: point,
        address: previousAddress,
        loading: true,
      );
      _cache(point, previousAddress);
      AreaAddress? address;
      try {
        address = await ref.read(addressServiceProvider).reverse(point);
      } catch (_) {
        /* Coordinates remain usable if the geocoder is unavailable. */
      }
      if (ref.mounted && request == _request) {
        state = LocationState(point: point, address: address);
        _cache(point, address);
      }
    } on LocationFailure catch (failure) {
      if (ref.mounted && request == _request) {
        state = LocationState(
          point: previous,
          address: previousAddress,
          failure: failure,
        );
      }
    } catch (_) {
      if (ref.mounted && request == _request) {
        state = LocationState(
          point: previous,
          address: previousAddress,
          failure: const LocationFailure(LocationProblem.unavailable),
        );
      }
    }
  }
}
