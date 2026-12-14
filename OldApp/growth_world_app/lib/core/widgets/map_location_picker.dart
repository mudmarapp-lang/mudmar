import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_snackbar.dart';

class MapLocationPicker extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;

  const MapLocationPicker({
    super.key,
    this.initialLat,
    this.initialLng,
  });

  @override
  State<MapLocationPicker> createState() => _MapLocationPickerState();
}

class _MapLocationPickerState extends State<MapLocationPicker> {
  late MapController _mapController;
  final TextEditingController _searchController = TextEditingController();
  LatLng? _selectedLocation;
  bool _isLoading = false;
  
  // Default to Riyadh center if no initial location
  final LatLng _defaultLocation = const LatLng(24.7136, 46.6753);

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    if (widget.initialLat != null && widget.initialLng != null) {
      _selectedLocation = LatLng(widget.initialLat!, widget.initialLng!);
    } else {
      _selectedLocation = _defaultLocation;
      _getCurrentLocation(moveToLocation: true); // Try to get current location on load
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation({bool moveToLocation = false}) async {
    if (!kIsWeb && !Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS) {
      if (!moveToLocation) {
        AppSnackbar.showError(context, 'Current location is not supported on this platform');
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) AppSnackbar.showError(context, 'Location services are disabled.');
        setState(() => _isLoading = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) AppSnackbar.showError(context, 'Location permissions are denied');
          setState(() => _isLoading = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) AppSnackbar.showError(context, 'Location permissions are permanently denied.');
        setState(() => _isLoading = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      final newLoc = LatLng(position.latitude, position.longitude);
      setState(() {
        _selectedLocation = newLoc;
        _isLoading = false;
      });
      _mapController.move(newLoc, 15.0);
    } catch (e) {
      if (mounted && !moveToLocation) {
        AppSnackbar.showError(context, 'Failed to get location: $e');
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchLocation() async {
    String query = _searchController.text.trim();
    if (query.isEmpty) return;
    
    // Automatically restrict search to Saudi Arabia
    if (!query.toLowerCase().contains('saudi arabia') && !query.contains('السعودية')) {
      query = '$query, Saudi Arabia';
    }

    setState(() => _isLoading = true);
    try {
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS)) {
        final dio = Dio();
        final res = await dio.get(
          'https://nominatim.openstreetmap.org/search',
          queryParameters: {
            'format': 'json',
            'q': query,
            'limit': 1,
          },
        );
        if (res.data != null && res.data is List && (res.data as List).isNotEmpty) {
          final first = (res.data as List).first;
          final lat = double.parse(first['lat'].toString());
          final lon = double.parse(first['lon'].toString());
          final newLoc = LatLng(lat, lon);
          setState(() {
            _selectedLocation = newLoc;
            _isLoading = false;
          });
          _mapController.move(newLoc, 15.0);
        } else {
          if (mounted) AppSnackbar.showError(context, 'No location found for "$query"');
          setState(() => _isLoading = false);
        }
        return;
      }

      List<Location> locations = await locationFromAddress(query);
      if (locations.isNotEmpty) {
        final newLoc = LatLng(locations.first.latitude, locations.first.longitude);
        setState(() {
          _selectedLocation = newLoc;
          _isLoading = false;
        });
        _mapController.move(newLoc, 15.0);
      } else {
        if (mounted) AppSnackbar.showError(context, 'No location found for "$query"');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, 'Failed to search location');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('owner.selectLocation'), style: AppTypography.textLg),
        backgroundColor: AppColors.pageBg,
        elevation: 0,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedLocation!,
              initialZoom: 13.0,
              onTap: (tapPosition, point) {
                setState(() {
                  _selectedLocation = point;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.mudmar.app',
              ),
              if (_selectedLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedLocation!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        color: AppColors.brand,
                        size: 40,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: Colors.black12, blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.black),
                decoration: InputDecoration(
                  hintText: tr('listings.searchFieldKeyword'),
                  hintStyle: const TextStyle(color: Colors.black54),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward, color: AppColors.brand),
                    onPressed: _searchLocation,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onSubmitted: (_) => _searchLocation(),
              ),
            ),
          ),
          Positioned(
            bottom: 90,
            right: 16,
            child: FloatingActionButton(
              heroTag: 'my_location_btn',
              onPressed: _getCurrentLocation,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.brand,
              child: _isLoading 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location),
            ),
          ),
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: ElevatedButton(
              onPressed: _selectedLocation == null
                  ? null
                  : () {
                      Navigator.of(context).pop(_selectedLocation);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(tr('common.save')),
            ),
          ),
        ],
      ),
    );
  }
}
