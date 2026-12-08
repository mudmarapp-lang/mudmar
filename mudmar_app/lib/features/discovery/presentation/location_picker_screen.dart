import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/location/address_service.dart';
import '../../../core/location/location_service.dart';
import '../../../core/location/place_search_service.dart';
import 'discovery_controller.dart';

final mapsConfiguredProvider = FutureProvider<bool>((ref) async {
  try {
    return await const MethodChannel(
          'sa.mudmar/maps_config',
        ).invokeMethod<bool>('isConfigured') ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
});

class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key});
  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  final _searchText = TextEditingController();
  GoogleMapController? _map;
  ResolvedLocation? _selected;
  List<PlaceSuggestion> _results = [];
  Timer? _searchDebounce;
  late final PlaceSearchService _places;
  GeoPoint? _gps;
  bool _resolving = false, _locating = false, _searching = false;
  String? _error;
  LocationFailure? _locationFailure;
  int _selectionRequest = 0, _searchRequest = 0;

  @override
  void initState() {
    super.initState();
    _places = ref.read(placeSearchServiceProvider);
    final previous = ref.read(locationProvider);
    if (previous.point != null && previous.address != null) {
      _selected = ResolvedLocation(previous.point!, previous.address!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (previous.point != null) {
        if (_selected == null) _selectPoint(previous.point!);
      } else {
        _currentLocation();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    unawaited(_places.endSession().catchError((Object _) {}));
    _searchText.dispose();
    _map?.dispose();
    super.dispose();
  }

  Future<void> _selectPoint(GeoPoint point) async {
    final request = ++_selectionRequest;
    final addressService = ref.read(addressServiceProvider);
    setState(() {
      _resolving = true;
      _error = null;
    });
    try {
      final address = await addressService.reverse(point);
      if (!mounted || request != _selectionRequest) return;
      if (address.isEmpty) throw StateError('No area name');
      setState(() {
        _selected = ResolvedLocation(point, address);
      });
      await _map?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(point.latitude, point.longitude), 16),
      );
    } catch (_) {
      if (mounted && request == _selectionRequest) {
        setState(
          () => _error =
              'تعذّر معرفة اسم المدينة والحي. جرّب تحديد الموقع مرة أخرى.',
        );
      }
    } finally {
      if (mounted && request == _selectionRequest) {
        setState(() => _resolving = false);
      }
    }
  }

  Future<void> _currentLocation() async {
    if (_locating) return;
    final request = ++_selectionRequest;
    final service = ref.read(locationServiceProvider);
    setState(() {
      _locating = true;
      _locationFailure = null;
      _error = null;
    });
    try {
      final point = await service.current();
      if (!mounted || request != _selectionRequest) return;
      setState(() => _gps = point);
      await _selectPoint(point);
    } on LocationFailure catch (failure) {
      if (mounted && request == _selectionRequest) {
        setState(() {
          _locationFailure = failure;
          _error = failure.message;
        });
      }
    } catch (_) {
      if (mounted && request == _selectionRequest) {
        setState(() => _error = 'تعذّر تحديد موقعك. أعد المحاولة.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    ++_searchRequest;
    setState(() {
      _results = [];
      _searching = false;
      _error = null;
    });
    if (text.trim().length < 2) return;
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _search(text),
    );
  }

  Future<void> _search(String text) async {
    _searchDebounce?.cancel();
    if (text.trim().length < 2) return;
    final request = ++_searchRequest;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final results = await _places.search(text.trim());
      if (!mounted || request != _searchRequest) return;
      setState(() {
        _results = results;
        if (results.isEmpty) {
          _error = 'لم نجد هذا المكان في السعودية. جرّب اسمًا آخر.';
        }
      });
    } catch (_) {
      if (mounted && request == _searchRequest) {
        setState(() => _error = 'تعذّر البحث عن الأماكن. أعد المحاولة.');
      }
    } finally {
      if (mounted && request == _searchRequest) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _chooseResult(PlaceSuggestion suggestion) async {
    _searchDebounce?.cancel();
    ++_searchRequest;
    final request = ++_selectionRequest;
    FocusScope.of(context).unfocus();
    setState(() {
      _results = [];
      _error = null;
      _searching = false;
      _resolving = true;
    });
    try {
      final result = await _places.resolve(suggestion);
      if (!mounted || request != _selectionRequest) return;
      setState(() => _selected = result);
      await _map?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(result.point.latitude, result.point.longitude),
          16,
        ),
      );
    } catch (_) {
      if (mounted && request == _selectionRequest) {
        setState(
          () => _error = 'تعذّر تحديد المكان. اختر مكانًا داخل السعودية.',
        );
      }
    } finally {
      if (mounted && request == _selectionRequest) {
        setState(() => _resolving = false);
      }
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final maps = ref.watch(mapsConfiguredProvider);
    final point = _selected?.point ?? ref.read(locationProvider).point;
    final canConfirm =
        _selected != null && !_resolving && !_locating && !_searching;
    return Scaffold(
      appBar: AppBar(
        title: const Text('حدد موقعك'),
        leading: BackButton(onPressed: _close),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _searchText,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'ابحث عن مكان في السعودية',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        tooltip: 'بحث',
                        onPressed: () => _search(_searchText.text),
                        icon: const Icon(Icons.arrow_forward),
                      ),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: maps.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, stack) =>
                        const Center(child: Text('تعذّر تحميل الخريطة')),
                    data: (configured) => !configured
                        ? const Center(
                            child: Text('خريطة Google غير متاحة حاليًا'),
                          )
                        : GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: point == null
                                  ? const LatLng(24.7136, 46.6753)
                                  : LatLng(point.latitude, point.longitude),
                              zoom: point == null ? 10 : 16,
                            ),
                            onMapCreated: (controller) {
                              if (!mounted) {
                                controller.dispose();
                                return;
                              }
                              _map = controller;
                              final selected = _selected;
                              if (selected != null) {
                                controller.moveCamera(
                                  CameraUpdate.newLatLngZoom(
                                    LatLng(
                                      selected.point.latitude,
                                      selected.point.longitude,
                                    ),
                                    16,
                                  ),
                                );
                              }
                            },
                            onTap: (position) => _selectPoint(
                              GeoPoint(position.latitude, position.longitude),
                            ),
                            myLocationEnabled: _gps != null,
                            myLocationButtonEnabled: false,
                            mapToolbarEnabled: false,
                            zoomControlsEnabled: false,
                            padding: const EdgeInsets.only(bottom: 20),
                            markers: {
                              if (_selected != null)
                                Marker(
                                  markerId: const MarkerId('selected'),
                                  position: LatLng(
                                    _selected!.point.latitude,
                                    _selected!.point.longitude,
                                  ),
                                  draggable: true,
                                  onDragEnd: (position) => _selectPoint(
                                    GeoPoint(
                                      position.latitude,
                                      position.longitude,
                                    ),
                                  ),
                                  infoWindow: InfoWindow(
                                    title: _selected!.address.label,
                                  ),
                                ),
                            },
                          ),
                  ),
                ),
                if (_results.isNotEmpty)
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: 16,
                    right: 16,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Material(
                        elevation: 4,
                        borderRadius: BorderRadius.circular(20),
                        clipBehavior: Clip.antiAlias,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 260),
                          child: ListView(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            children: [
                              for (final result in _results)
                                ListTile(
                                  leading: const Icon(
                                    Icons.location_on_outlined,
                                  ),
                                  title: Text(result.title),
                                  subtitle: result.subtitle.isEmpty
                                      ? null
                                      : Text(result.subtitle),
                                  onTap: () => _chooseResult(result),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 16,
                  left: 16,
                  child: FloatingActionButton.small(
                    heroTag: 'current-location',
                    tooltip: 'موقعي الحالي',
                    onPressed: _locating ? null : _currentLocation,
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.brand,
                    child: _locating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_resolving) const LinearProgressIndicator(),
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    if (_locationFailure?.problem == LocationProblem.disabled ||
                        _locationFailure?.problem ==
                            LocationProblem.deniedForever)
                      TextButton(
                        onPressed: () => ref
                            .read(locationServiceProvider)
                            .openSettings(
                              app:
                                  _locationFailure?.problem ==
                                  LocationProblem.deniedForever,
                            ),
                        child: const Text('فتح الإعدادات'),
                      ),
                  ],
                  Text(
                    _selected?.address.label ?? 'اختر مكانًا في السعودية',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'ابحث أو اضغط على الخريطة لتحديد الموقع',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: !canConfirm
                        ? null
                        : () {
                            ref
                                .read(locationProvider.notifier)
                                .selectLocation(_selected!);
                            _close();
                          },
                    child: const Text('تأكيد الموقع'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
