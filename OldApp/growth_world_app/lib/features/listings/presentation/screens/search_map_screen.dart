import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/nearby_listings_provider.dart';

class SearchMapScreen extends ConsumerStatefulWidget {
  final LatLng? initialLocation;
  final double? initialRadius;

  const SearchMapScreen({
    super.key,
    this.initialLocation,
    this.initialRadius,
  });

  @override
  ConsumerState<SearchMapScreen> createState() => _SearchMapScreenState();
}

class _SearchMapScreenState extends ConsumerState<SearchMapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;
  bool _isLoadingLocation = true;
  double _searchRadiusKm = 10.0;
  LatLng? _pinpointLocation;
  final TextEditingController _mapSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialRadius != null) {
      _searchRadiusKm = widget.initialRadius!;
    }
    
    if (widget.initialLocation != null) {
      _currentLocation = widget.initialLocation;
      _pinpointLocation = widget.initialLocation;
      _isLoadingLocation = false;
      _searchInArea();
    } else {
      _getUserLocation();
    }
  }

  @override
  void dispose() {
    _mapSearchController.dispose();
    super.dispose();
  }

  Future<void> _searchCityOnMap(String query) async {
    if (query.trim().isEmpty) return;
    try {
      LatLng? latLng;

      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS)) {
        final dio = Dio();
        final res = await dio.get(
          'https://nominatim.openstreetmap.org/search',
          queryParameters: {
            'format': 'json',
            'q': query.trim(),
            'countrycodes': 'sa',
            'accept-language': 'ar',
            'limit': 1,
          },
        );
        if (res.data != null && res.data is List && (res.data as List).isNotEmpty) {
          final first = (res.data as List).first;
          latLng = LatLng(
            double.parse(first['lat'].toString()),
            double.parse(first['lon'].toString()),
          );
        }
      } else {
        final locations = await locationFromAddress("${query.trim()}, السعودية");
        if (locations.isNotEmpty) {
          latLng = LatLng(locations.first.latitude, locations.first.longitude);
        }
      }

      if (latLng != null) {
        setState(() {
          _currentLocation = latLng;
          _pinpointLocation = latLng;
        });
        _mapController.move(latLng, 12.0);
        _searchInArea();
      } else {
        throw Exception('No results');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('common.noResults')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _getUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _useDefaultLocation();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _useDefaultLocation();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _useDefaultLocation();
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _pinpointLocation = _currentLocation;
          _isLoadingLocation = false;
        });
        _searchInArea();
      }
    } catch (e) {
      _useDefaultLocation();
    }
  }

  void _useDefaultLocation() {
    if (mounted) {
      setState(() {
        _currentLocation = const LatLng(24.7136, 46.6753); // Default to Riyadh
        _pinpointLocation = _currentLocation;
        _isLoadingLocation = false;
      });
      _searchInArea();
    }
  }

  void _searchInArea() {
    if (_pinpointLocation == null) return;
    if (mounted) {
      ref.read(nearbyListingsProvider.notifier).fetchNearbyListings(
        lat: _pinpointLocation!.latitude,
        lng: _pinpointLocation!.longitude,
        maxKm: _searchRadiusKm,
        limit: 50,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nearbyState = ref.watch(nearbyListingsProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Stack(
        children: [
          if (_isLoadingLocation)
            const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
          else
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation!,
                initialZoom: 13.0,
                onTap: (tapPosition, point) {
                  setState(() {
                    _pinpointLocation = point;
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.mudmar.app',
                ),
                if (_pinpointLocation != null)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: _pinpointLocation!,
                        color: AppColors.brand.withOpacity(0.15),
                        borderColor: AppColors.brand,
                        borderStrokeWidth: 2,
                        useRadiusInMeter: true,
                        radius: _searchRadiusKm * 1000,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    // Pinpoint marker
                    if (_pinpointLocation != null)
                      Marker(
                        point: _pinpointLocation!,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.brand,
                          size: 40,
                        ),
                      ),
                    
                    // Listings markers
                    ...nearbyState.maybeWhen(
                      data: (listings) => listings.map((listing) {
                        if (listing.location == null || listing.location!.lat == null || listing.location!.lng == null) return null;
                        return Marker(
                          point: LatLng(listing.location!.lat!, listing.location!.lng!),
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () {
                              _showListingDetails(context, listing);
                            },
                            child: const Icon(
                              Icons.location_on,
                              color: AppColors.danger,
                              size: 40,
                            ),
                          ),
                        );
                      }).whereType<Marker>().toList(),
                      orElse: () => [],
                    ),
                  ],
                ),
              ],
            ),
          
          // Header / Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _mapSearchController,
                      style: AppTypography.textSm.copyWith(color: Colors.white),
                      textInputAction: TextInputAction.search,
                      onSubmitted: _searchCityOnMap,
                      decoration: InputDecoration(
                        hintText: tr('common.cityPlaceholder'),
                        hintStyle: AppTypography.textSm.copyWith(color: AppColors.textMuted),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        prefixIcon: const Icon(Icons.search, color: AppColors.textMuted, size: 20),
                        suffixIcon: GestureDetector(
                          onTap: () => _searchCityOnMap(_mapSearchController.text),
                          child: Container(
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.brand.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.arrow_forward, color: AppColors.brand, size: 18),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Panel (Slider and Search Button)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16).copyWith(
                bottom: MediaQuery.of(context).padding.bottom + 16,
              ),
              decoration: const BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'نطاق البحث: ${_searchRadiusKm.toInt()} كم',
                        style: AppTypography.textLg.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          if (_currentLocation != null) {
                            setState(() {
                              _pinpointLocation = _currentLocation;
                            });
                            _mapController.move(_currentLocation!, 13.0);
                          }
                        },
                        icon: const Icon(Icons.my_location, color: AppColors.brand),
                        tooltip: 'موقعي الحالي',
                      ),
                    ],
                  ),
                  Slider(
                    value: _searchRadiusKm,
                    min: 1,
                    max: 50,
                    divisions: 49,
                    activeColor: AppColors.brand,
                    inactiveColor: Colors.white24,
                    onChanged: (val) {
                      setState(() {
                        _searchRadiusKm = val;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      if (_pinpointLocation != null) {
                        context.pop({
                          'location': _pinpointLocation,
                          'radius': _searchRadiusKm,
                        });
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'بحث في النطاق',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Loading Overlay
          if (nearbyState.isLoading && !_isLoadingLocation)
            const Positioned(
              top: 100,
              left: 0,
              right: 0,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            ),
        ],
      ),
    );
  }

  void _showListingDetails(BuildContext context, dynamic listing) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                listing.name,
                style: AppTypography.textLg.copyWith(
                  fontWeight: AppTypography.fontBold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              if (listing.startingPrice != null)
                Text(
                  'تبدأ من ${listing.startingPrice?.toInt()} ر.س',
                  style: AppTypography.textLg.copyWith(
                    color: AppColors.brand,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  context.pop();
                  context.push('/listings/${listing.slug ?? listing.id}');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  tr('common.viewDetails'),
                  style: const TextStyle(color: Colors.black),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
