import '../../../core/design/shimmer.dart';
import '../../../l10n/localization.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/design_asset.dart';
import '../../../core/location/location_service.dart';
import '../../../core/location/place_search_service.dart';
import '../../../core/network/maps_config.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'map_controller.dart';
import 'map_filters.dart';
import 'map_marker.dart';
import 'widgets/discovery_shell.dart';
export 'map_controller.dart'
    show mapFeedProvider, mapCenterProvider, mapRadiusKm;

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _map;
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  late final PlaceSearchService _places;
  Timer? _searchDebounce, _cameraDebounce;
  List<PlaceSuggestion> _suggestions = [];
  GeoPoint? _cameraTarget;
  double? _radiusDraft;
  bool _fittingRadius = false;
  bool _locating = true, _searching = false, _resolving = false;
  bool _showSuggestions = false;
  LocationFailure? _locationFailure;
  String? _searchError;
  int _searchRequest = 0, _locationRequest = 0;

  @override
  void initState() {
    super.initState();
    _places = ref.read(placeSearchServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _locate();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _cameraDebounce?.cancel();
    _search.dispose();
    _searchFocus.dispose();
    _map?.dispose();
    unawaited(_places.endSession().catchError((Object _) {}));
    super.dispose();
  }

  LatLng _latLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

  Future<void> _locate() async {
    final request = ++_locationRequest;
    _cameraDebounce?.cancel();
    setState(() {
      _locating = true;
      _locationFailure = null;
      ref.read(mapSelectionProvider.notifier).select(null);
    });
    try {
      final point = await ref.read(locationServiceProvider).current();
      if (!mounted || request != _locationRequest) return;
      await _moveCenter(point);
    } on LocationFailure catch (failure) {
      if (mounted && request == _locationRequest) {
        setState(() => _locationFailure = failure);
      }
    } catch (_) {
      if (mounted && request == _locationRequest) {
        setState(
          () => _locationFailure = const LocationFailure(
            LocationProblem.unavailable,
          ),
        );
      }
    } finally {
      if (mounted && request == _locationRequest) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _moveCenter(GeoPoint point) async {
    _cameraDebounce?.cancel();
    _cameraTarget = point;
    setState(() {
      ref.read(mapSelectionProvider.notifier).select(null);
      _showSuggestions = false;
    });
    final old = ref.read(mapCenterProvider);
    ref.read(mapCenterProvider.notifier).move(point);
    if (old?.latitude == point.latitude && old?.longitude == point.longitude) {
      ref.invalidate(mapFeedProvider);
    }
    await _map?.animateCamera(CameraUpdate.newLatLngZoom(_latLng(point), 13));
  }

  void _cameraIdle() {
    if (_fittingRadius) {
      _fittingRadius = false;
      _cameraTarget = ref.read(mapCenterProvider);
      return;
    }
    final target = _cameraTarget;
    if (target == null || _locating || _resolving) return;
    final current = ref.read(mapCenterProvider);
    // Ignore small native-camera rounding differences after programmatic moves.
    if (current != null &&
        (target.latitude - current.latitude).abs() < .0001 &&
        (target.longitude - current.longitude).abs() < .0001) {
      return;
    }
    _cameraDebounce?.cancel();
    _cameraDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref.read(mapSelectionProvider.notifier).select(null);
      ref.read(mapCenterProvider.notifier).move(target);
    });
  }

  Future<void> _fitRadius(double radiusKm) async {
    final controller = _map;
    final center = ref.read(mapCenterProvider);
    if (controller == null || center == null) return;
    // Bounds of a spherical circle, with distance expressed in kilometres.
    final angularRadius = radiusKm / 6371;
    final latitude = center.latitude * math.pi / 180;
    final latitudeDelta = angularRadius * 180 / math.pi;
    final longitudeDelta =
        math.asin(math.sin(angularRadius) / math.cos(latitude)) * 180 / math.pi;
    _cameraDebounce?.cancel();
    _fittingRadius = true;
    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(
              center.latitude - latitudeDelta,
              center.longitude - longitudeDelta,
            ),
            northeast: LatLng(
              center.latitude + latitudeDelta,
              center.longitude + longitudeDelta,
            ),
          ),
          24,
        ),
      );
    } catch (_) {
      _fittingRadius = false;
    }
  }

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    final request = ++_searchRequest;
    setState(() {
      _suggestions = [];
      _resolving = false;
      _searchError = null;
      _showSuggestions = text.trim().isNotEmpty;
      _searching = text.trim().isNotEmpty;
    });
    if (text.trim().isEmpty) return;
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _searchPlaces(text, request),
    );
  }

  Future<void> _searchPlaces(String text, int request) async {
    try {
      final results = await _places.search(text);
      if (!mounted || request != _searchRequest) return;
      setState(() {
        _suggestions = results;
        _searching = false;
        _searchError = results.isEmpty
            ? context.l10n.weCouldnTFindThisPlaceIn
            : null;
      });
    } catch (_) {
      if (mounted && request == _searchRequest) {
        setState(() {
          _searching = false;
          _searchError = context.l10n.unableToSearchForPlacesPleaseTry;
        });
      }
    }
  }

  Future<void> _choose(PlaceSuggestion suggestion) async {
    final request = ++_searchRequest;
    ++_locationRequest;
    _searchDebounce?.cancel();
    _searchFocus.unfocus();
    setState(() {
      _resolving = true;
      _locating = false;
      _searching = false;
      _suggestions = [];
      _searchError = null;
    });
    try {
      final result = await _places.resolve(suggestion);
      if (!mounted || request != _searchRequest) return;
      _search.text = suggestion.title;
      setState(() => _locationFailure = null);
      await _moveCenter(result.point);
    } catch (_) {
      if (mounted && request == _searchRequest) {
        setState(() {
          _searchError = context.l10n.unableToLocateThisPlaceChooseA;
          _showSuggestions = true;
        });
      }
    } finally {
      if (mounted && request == _searchRequest) {
        setState(() => _resolving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = ref.watch(mapCenterProvider);
    final selectedRadius = ref.watch(mapRadiusProvider);
    final double radius = _radiusDraft ?? selectedRadius;
    final centerIcon = ref.watch(mapCenterMarkerProvider).asData?.value;
    final feed = ref.watch(mapFeedProvider);
    final venues = feed.asData?.value.items ?? <Venue>[];
    final selected = venues
        .where((place) => place.id == ref.watch(mapSelectionProvider))
        .firstOrNull;
    final markerIcons = <String, BitmapDescriptor>{};
    for (final venue in venues) {
      if (venue.point == null) continue;
      final normal = ref.watch(mapMarkerProvider((venue, false))).asData?.value;
      final icon = selected?.id == venue.id
          ? ref.watch(mapMarkerProvider((venue, true))).asData?.value ?? normal
          : normal;
      if (icon != null) markerIcons[venue.id] = icon;
    }
    return Scaffold(
      bottomNavigationBar: const DiscoveryNavigation(),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: ref
                  .watch(mapsConfiguredProvider)
                  .when(
                    loading: () => const Shimmer(
                      child: SkeletonBlock(double.infinity, radius: 0),
                    ),
                    error: (_, _) =>
                        Center(child: Text(context.l10n.unableToLoadTheMap)),
                    data: (configured) => !configured
                        ? Center(
                            child: Text(
                              context.l10n.googleMapsIsCurrentlyUnavailable,
                            ),
                          )
                        : GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: center == null
                                  ? const LatLng(24.7136, 46.6753)
                                  : _latLng(center),
                              zoom: 13,
                            ),
                            onMapCreated: (controller) {
                              if (!mounted) {
                                controller.dispose();
                                return;
                              }
                              _map = controller;
                              final point = ref.read(mapCenterProvider);
                              if (point != null) {
                                controller.moveCamera(
                                  CameraUpdate.newLatLngZoom(
                                    _latLng(point),
                                    13,
                                  ),
                                );
                              }
                            },
                            onCameraMove: (position) =>
                                _cameraTarget = GeoPoint(
                                  position.target.latitude,
                                  position.target.longitude,
                                ),
                            onCameraMoveStarted: () =>
                                _cameraDebounce?.cancel(),
                            onCameraIdle: _cameraIdle,
                            onTap: (_) {
                              _searchFocus.unfocus();
                              setState(() {
                                ref
                                    .read(mapSelectionProvider.notifier)
                                    .select(null);
                                _showSuggestions = false;
                              });
                            },
                            zoomControlsEnabled: false,
                            myLocationButtonEnabled: false,
                            mapToolbarEnabled: false,
                            padding: const EdgeInsets.only(
                              top: 90,
                              bottom: 166,
                            ),
                            markers: {
                              if (center != null && centerIcon != null)
                                Marker(
                                  markerId: const MarkerId('search-center'),
                                  position: _latLng(center),
                                  anchor: const Offset(.5, .5),
                                  icon: centerIcon,
                                  zIndexInt: 3,
                                  consumeTapEvents: true,
                                ),
                              for (final venue in venues)
                                if (markerIcons[venue.id] case final icon?)
                                  Marker(
                                    markerId: MarkerId(venue.id),
                                    anchor: const Offset(.5, .45),
                                    position: _latLng(venue.point!),
                                    consumeTapEvents: true,
                                    zIndexInt: selected?.id == venue.id ? 2 : 1,
                                    icon: icon,
                                    onTap: () {
                                      _searchFocus.unfocus();
                                      setState(() {
                                        ref
                                            .read(mapSelectionProvider.notifier)
                                            .select(venue.id);
                                        _showSuggestions = false;
                                      });
                                    },
                                  ),
                            },
                            circles: {
                              if (center != null)
                                Circle(
                                  circleId: const CircleId('search-radius'),
                                  center: _latLng(center),
                                  radius: radius * 1000,
                                  fillColor: AppColors.brand.withValues(
                                    alpha: .08,
                                  ),
                                  strokeColor: AppColors.brand.withValues(
                                    alpha: .6,
                                  ),
                                  strokeWidth: 2,
                                ),
                            },
                          ),
                  ),
            ),
            const PositionedDirectional(
              top: 0,
              end: 0,
              start: 0,
              height: 160,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.paper, Color(0x00F7F8F2)],
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: 16,
              end: 16,
              start: 16,
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: DesignAsset('map_imgIconSearch', size: 22),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _search,
                        focusNode: _searchFocus,
                        onChanged: _onSearchChanged,
                        onTap: () {
                          if (_search.text.isNotEmpty) {
                            setState(() => _showSuggestions = true);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: context.l10n.searchForALocation,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    if (_search.text.isNotEmpty)
                      IconButton(
                        tooltip: context.l10n.clearSearch,
                        onPressed: () {
                          _search.clear();
                          _onSearchChanged('');
                        },
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    IconButton(
                      tooltip: context.l10n.filter,
                      onPressed: () {
                        setState(() => _showSuggestions = false);
                        showMapFilters(context, ref, fixedRadius: true);
                      },
                      icon: const DesignAsset(
                        'map_imgIconSlidersHorizontal',
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showSuggestions)
              PositionedDirectional(
                top: 80,
                end: 16,
                start: 16,
                child: Material(
                  color: Colors.white,
                  elevation: 4,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: _searching && !_resolving
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: SkeletonRows(count: 2),
                          )
                        : _resolving
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: LinearProgressIndicator(),
                          )
                        : _searchError != null
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_searchError!),
                                TextButton(
                                  onPressed: () =>
                                      _onSearchChanged(_search.text),
                                  child: Text(context.l10n.tryAgain),
                                ),
                              ],
                            ),
                          )
                        : ListView(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            children: [
                              for (final suggestion in _suggestions)
                                ListTile(
                                  leading: const Icon(
                                    Icons.location_on_outlined,
                                  ),
                                  title: Text(suggestion.title),
                                  subtitle: Text(suggestion.subtitle),
                                  onTap: () => _choose(suggestion),
                                ),
                            ],
                          ),
                  ),
                ),
              ),
            if (_locating || _resolving)
              const PositionedDirectional(
                top: 78,
                end: 24,
                start: 24,
                child: LinearProgressIndicator(),
              ),
            PositionedDirectional(
              start: 16,
              end: 80,
              bottom: selected == null ? 24 : 160,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                  child: Row(
                    children: [
                      Text(
                        context.l10n.km2(
                          formatNumber(radius, context.l10n.localeName),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: radius,
                          min: 1,
                          max: 10,
                          divisions: 9,
                          label: context.l10n.km2(
                            formatNumber(radius, context.l10n.localeName),
                          ),
                          onChanged: (value) =>
                              setState(() => _radiusDraft = value),
                          onChangeEnd: (value) {
                            ref.read(mapRadiusProvider.notifier).update(value);
                            setState(() => _radiusDraft = null);
                            unawaited(_fitRadius(value));
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: 16,
              bottom: selected == null ? 24 : 160,
              child: FloatingActionButton.small(
                heroTag: 'map-recenter',
                tooltip: context.l10n.myCurrentLocation,
                onPressed: _locating ? null : _locate,
                backgroundColor: Colors.white,
                child: const DesignAsset('map_imgIconNavigation'),
              ),
            ),
            if (!_locating && (center == null || _locationFailure != null))
              PositionedDirectional(
                end: 72,
                start: 16,
                bottom: 88,
                child: _message(
                  _locationFailure?.message(context.l10n) ??
                      context.l10n.allowLocationAccessOrSearchForA,
                  _locate,
                  context.l10n.findMyLocationAgain,
                  settings:
                      _locationFailure?.problem == LocationProblem.disabled ||
                      _locationFailure?.problem ==
                          LocationProblem.deniedForever,
                ),
              ),
            if (center != null && feed.hasError && _locationFailure == null)
              PositionedDirectional(
                end: 72,
                start: 16,
                bottom: 88,
                child: _message(
                  context.l10n.unableToLoadPlaces,
                  () => ref.invalidate(mapFeedProvider),
                  context.l10n.tryAgain,
                ),
              ),
            if (feed.asData?.value.loadMoreError != null)
              PositionedDirectional(
                top: 90,
                end: 16,
                start: 16,
                child: _message(
                  context.l10n.unableToLoadSomePlaces,
                  ref.read(mapFeedProvider.notifier).retryRemaining,
                  context.l10n.tryAgain,
                ),
              ),
            if (!_locating &&
                !_resolving &&
                (feed.isLoading || feed.asData?.value.loadingMore == true))
              const PositionedDirectional(
                top: 78,
                end: 24,
                start: 24,
                child: Shimmer(child: SkeletonBlock(8)),
              ),
            if (selected != null)
              PositionedDirectional(
                end: 16,
                start: 16,
                bottom: 24,
                height: 120,
                child: MapVenuePreview(venue: selected),
              ),
            if (center != null &&
                feed.hasValue &&
                !feed.hasError &&
                _locationFailure == null &&
                !feed.isLoading &&
                venues.isEmpty &&
                _radiusDraft == null)
              PositionedDirectional(
                end: 72,
                start: 16,
                bottom: 88,
                child: _message(
                  context.l10n.noPlacesMatchYourSearchWithinKm(
                    formatNumber(selectedRadius, context.l10n.localeName),
                  ),
                  () => showMapFilters(context, ref, fixedRadius: true),
                  context.l10n.adjustFilters,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _message(
    String text,
    VoidCallback action,
    String label, {
    bool settings = false,
  }) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text),
          TextButton(onPressed: action, child: Text(label)),
          if (settings)
            TextButton(
              onPressed: () => ref
                  .read(locationServiceProvider)
                  .openSettings(
                    app:
                        _locationFailure?.problem ==
                        LocationProblem.deniedForever,
                  ),
              child: Text(context.l10n.openSettings),
            ),
        ],
      ),
    ),
  );
}

class MapVenuePreview extends StatelessWidget {
  const MapVenuePreview({super.key, required this.venue});
  final Venue venue;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: const BorderSide(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push('/places/${venue.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    venue.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  DefaultTextStyle.merge(
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                    child: Row(
                      children: [
                        if (venue.rating != null) ...[
                          const DesignAsset('map_imgIconStar', size: 12),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          venue.rating == null
                              ? context.l10n.unrated
                              : formatNumber(
                                  venue.rating!,
                                  context.l10n.localeName,
                                ),
                          textDirection: TextDirection.ltr,
                        ),
                        if (venue.distance != null) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('·'),
                          ),
                          Text(formatDistance(venue.distance!, context.l10n)),
                        ],
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('·'),
                        ),
                        Flexible(
                          child: Text(
                            venue.openNow
                                ? context.l10n.openNow
                                : context.l10n.closedNow,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    venue.priceLabel(context.l10n),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 92,
                height: 96,
                child: venue.image.isEmpty
                    ? const Icon(Icons.image_not_supported_outlined)
                    : Image.network(
                        venue.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.image_not_supported_outlined),
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
