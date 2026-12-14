import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';
import 'package:dio/dio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../../../../core/widgets/map_location_picker.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../controllers/add_listing_form_provider.dart';

class AddListingStep2Screen extends ConsumerStatefulWidget {
  const AddListingStep2Screen({super.key});

  @override
  ConsumerState<AddListingStep2Screen> createState() =>
      _AddListingStep2ScreenState();
}

class _AddListingStep2ScreenState extends ConsumerState<AddListingStep2Screen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _addressArController;
  late TextEditingController _addressEnController;
  late TextEditingController _cityArController;
  late TextEditingController _cityEnController;
  late TextEditingController _districtArController;
  late TextEditingController _districtEnController;
  late TextEditingController _googleMapsUrlController;
  double? _lat;
  double? _lng;
  bool _is24Hours = false;
  late OperatingHours _operatingHours;

  @override
  void initState() {
    super.initState();
    final state = ref.read(addListingFormProvider);
    _addressArController = TextEditingController(text: state.addressAr);
    _addressEnController = TextEditingController(text: state.addressEn);
    _cityArController = TextEditingController(text: state.cityAr);
    _cityEnController = TextEditingController(text: state.cityEn);
    _districtArController = TextEditingController(text: state.districtAr);
    _districtEnController = TextEditingController(text: state.districtEn);
    _googleMapsUrlController = TextEditingController(text: state.googleMapsUrl);
    _lat = state.lat;
    _lng = state.lng;
    _is24Hours = state.is24Hours;
    _operatingHours = state.operatingHours.clone();
  }

  @override
  void dispose() {
    _addressArController.dispose();
    _addressEnController.dispose();
    _cityArController.dispose();
    _cityEnController.dispose();
    _districtArController.dispose();
    _districtEnController.dispose();
    _googleMapsUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          initialLat: _lat,
          initialLng: _lng,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _lat = result.latitude;
        _lng = result.longitude;
      });

      try {
        if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS)) {
          final dio = Dio();
          final resAr = await dio.get(
            'https://nominatim.openstreetmap.org/reverse',
            queryParameters: {
              'format': 'json',
              'lat': result.latitude,
              'lon': result.longitude,
              'accept-language': 'ar',
            },
          );
          final resEn = await dio.get(
            'https://nominatim.openstreetmap.org/reverse',
            queryParameters: {
              'format': 'json',
              'lat': result.latitude,
              'lon': result.longitude,
              'accept-language': 'en',
            },
          );

          if (resAr.data != null && resEn.data != null) {
            final addrAr = resAr.data['address'] as Map<String, dynamic>? ?? {};
            final addrEn = resEn.data['address'] as Map<String, dynamic>? ?? {};

            final cityAr = addrAr['city'] ?? addrAr['town'] ?? addrAr['village'] ?? addrAr['state'] ?? '';
            final cityEn = addrEn['city'] ?? addrEn['town'] ?? addrEn['village'] ?? addrEn['state'] ?? '';
            
            final distAr = addrAr['suburb'] ?? addrAr['neighbourhood'] ?? addrAr['residential'] ?? addrAr['city_district'] ?? '';
            final distEn = addrEn['suburb'] ?? addrEn['neighbourhood'] ?? addrEn['residential'] ?? addrEn['city_district'] ?? '';

            final streetAr = addrAr['road'] ?? '';
            final streetEn = addrEn['road'] ?? '';

            setState(() {
              if (cityAr.toString().isNotEmpty) _cityArController.text = cityAr.toString();
              if (cityEn.toString().isNotEmpty) _cityEnController.text = cityEn.toString();
              
              if (distAr.toString().isNotEmpty) _districtArController.text = distAr.toString();
              if (distEn.toString().isNotEmpty) _districtEnController.text = distEn.toString();

              final combinedAr = [streetAr, distAr, cityAr].where((e) => e.toString().trim().isNotEmpty).join(', ');
              final combinedEn = [streetEn, distEn, cityEn].where((e) => e.toString().trim().isNotEmpty).join(', ');

              if (combinedAr.isNotEmpty) _addressArController.text = combinedAr;
              if (combinedEn.isNotEmpty) _addressEnController.text = combinedEn;
            });
          }
          return;
        }

        await setLocaleIdentifier('ar_SA');
        final placemarks = await placemarkFromCoordinates(result.latitude, result.longitude);
        await setLocaleIdentifier('en_US');
        final placemarksEn = await placemarkFromCoordinates(result.latitude, result.longitude);
        if (placemarks.isNotEmpty) {
          final pAr = placemarks.first;
          final pEn = placemarksEn.isNotEmpty ? placemarksEn.first : pAr;
          
          setState(() {
            _cityArController.text = pAr.administrativeArea ?? pAr.locality ?? _cityArController.text;
            _cityEnController.text = pEn.administrativeArea ?? pEn.locality ?? _cityEnController.text;
            _districtArController.text = pAr.subLocality ?? pAr.subAdministrativeArea ?? _districtArController.text;
            _districtEnController.text = pEn.subLocality ?? pEn.subAdministrativeArea ?? _districtEnController.text;
            _addressArController.text = '${pAr.street}, ${pAr.subLocality}, ${pAr.locality}';
            _addressEnController.text = '${pEn.street}, ${pEn.subLocality}, ${pEn.locality}';
          });
        }
      } catch (e) {
        debugPrint('Geocoding error: $e');
        if (context.mounted) {
          AppSnackbar.showError(context, 'Could not auto-fill address: $e');
        }
      }
    }
  }

  void _nextStep() {
    if (_formKey.currentState!.validate()) {
      final currentState = ref.read(addListingFormProvider);
      final newState = currentState.clone()
        ..addressAr = _addressArController.text
        ..addressEn = _addressEnController.text
        ..cityAr = _cityArController.text
        ..cityEn = _cityEnController.text
        ..districtAr = _districtArController.text
        ..districtEn = _districtEnController.text
        ..googleMapsUrl = _googleMapsUrlController.text
        ..lat = _lat
        ..lng = _lng
        ..is24Hours = _is24Hours
        ..operatingHours = _operatingHours.clone();

      ref.read(addListingFormProvider.notifier).updateState(newState);
      context.pushNamed('listing_editor_step3');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('owner.addListing'), style: AppTypography.textXl),
        backgroundColor: AppColors.pageBg,
        elevation: 0,
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: StepIndicator(
              currentStep: 2,
              stepTitles: [
                'owner.basicInfo',
                'owner.mainBranchLocation',
                'owner.contactInfo',
                'owner.uploadImages',
              ],
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  Text(tr('owner.mainBranchLocation'), style: AppTypography.text2xl),
                  const SizedBox(height: 24),

                  OutlinedButton.icon(
                    onPressed: _pickLocation,
                    icon: const Icon(Icons.map, color: AppColors.brand),
                    label: Text(
                      _lat != null
                          ? '${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)}'
                          : tr('owner.selectLocation'),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      foregroundColor: AppColors.brand,
                      side: const BorderSide(color: AppColors.brand),
                    ),
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _cityArController,
                    hintText: tr('owner.cityAr'),
                    validator: (value) =>
                        value!.isEmpty ? tr('validation.required') : null,
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _cityEnController,
                    hintText: tr('owner.cityEn'),
                    validator: (value) =>
                        value!.isEmpty ? tr('validation.required') : null,
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _districtArController,
                    hintText: tr('owner.districtAr'),
                    validator: (value) =>
                        value!.isEmpty ? tr('validation.required') : null,
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _districtEnController,
                    hintText: tr('owner.districtEn'),
                    validator: (value) =>
                        value!.isEmpty ? tr('validation.required') : null,
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _addressArController,
                    hintText: tr('owner.addressAr'),
                    validator: (value) =>
                        value!.isEmpty ? tr('validation.required') : null,
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _addressEnController,
                    hintText: tr('owner.addressEn'),
                    validator: (value) =>
                        value!.isEmpty ? tr('validation.required') : null,
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _googleMapsUrlController,
                    hintText: tr('owner.googleMapsUrl'),
                    validator: (value) {
                      if (value != null && value.isNotEmpty && !value.startsWith('http')) {
                        return 'Invalid URL';
                      }
                      if (value!.isEmpty && _lat == null) {
                        return tr('validation.required');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  SwitchListTile(
                    title: Text(
                      tr('owner.is24Hours'),
                      style: AppTypography.textLg,
                    ),
                    value: _is24Hours,
                    onChanged: (val) {
                      setState(() {
                        _is24Hours = val;
                      });
                    },
                    activeColor: AppColors.brand,
                    contentPadding: EdgeInsets.zero,
                  ),
                  
                  if (!_is24Hours) ...[
                    const SizedBox(height: 16),
                    _buildOperatingHours(),
                  ],

                  const SizedBox(height: 40),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            // Save current state before going back
                            final currentState = ref.read(
                              addListingFormProvider,
                            );
                            final newState = currentState.clone()
                              ..addressAr = _addressArController.text
                              ..addressEn = _addressEnController.text
                              ..cityAr = _cityArController.text
                              ..cityEn = _cityEnController.text
                              ..districtAr = _districtArController.text
                              ..districtEn = _districtEnController.text
                              ..googleMapsUrl = _googleMapsUrlController.text
                              ..is24Hours = _is24Hours
                              ..operatingHours = _operatingHours.clone();
                            ref
                                .read(addListingFormProvider.notifier)
                                .updateState(newState);
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: AppColors.brand),
                          ),
                          child: Text(
                            tr('common.back'),
                            style: const TextStyle(color: AppColors.brand),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _nextStep,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brand,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: AppTypography.textXl,
                          ),
                          child: Text(tr('common.next')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOperatingHours() {
    final days = {
      'sunday': _operatingHours.sunday,
      'monday': _operatingHours.monday,
      'tuesday': _operatingHours.tuesday,
      'wednesday': _operatingHours.wednesday,
      'thursday': _operatingHours.thursday,
      'friday': _operatingHours.friday,
      'saturday': _operatingHours.saturday,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('owner.operatingHours'),
          style: AppTypography.textXl,
        ),
        const SizedBox(height: 12),
        ...days.entries.map((entry) {
          final dayName = entry.key;
          final dayData = entry.value;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              children: [
                Checkbox(
                  value: dayData.isOpen,
                  onChanged: (val) {
                    setState(() {
                      dayData.isOpen = val ?? false;
                    });
                  },
                  activeColor: AppColors.brand,
                ),
                SizedBox(
                  width: 80,
                  child: Text(tr('common.$dayName'), style: AppTypography.textBase),
                ),
                if (dayData.isOpen) ...[
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(context, dayData, true),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          dayData.open,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text('-', style: TextStyle(color: Colors.white)),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(context, dayData, false),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          dayData.close,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ] else
                  Expanded(
                    child: Text(
                      tr('owner.closed'),
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  )
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  Future<void> _pickTime(BuildContext context, DayHours dayData, bool isOpenTime) async {
    final initialTime = isOpenTime ? dayData.open : dayData.close;
    final parts = initialTime.split(':');
    final initialTimeOfDay = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );

    final selected = await showTimePicker(
      context: context,
      initialTime: initialTimeOfDay,
    );

    if (selected != null) {
      final selectedMinutes = selected.hour * 60 + selected.minute;
      
      if (isOpenTime) {
        final closeParts = dayData.close.split(':');
        final closeMinutes = (int.tryParse(closeParts[0]) ?? 0) * 60 + (closeParts.length > 1 ? (int.tryParse(closeParts[1]) ?? 0) : 0);
        if (selectedMinutes >= closeMinutes) {
          SnackbarUtils.showError(
            context,
            'ساعة الفتح يجب أن تكون قبل الإغلاق',
          );
          return;
        }
      } else {
        final openParts = dayData.open.split(':');
        final openMinutes = (int.tryParse(openParts[0]) ?? 0) * 60 + (openParts.length > 1 ? (int.tryParse(openParts[1]) ?? 0) : 0);
        if (selectedMinutes <= openMinutes) {
          SnackbarUtils.showError(
            context,
            'ساعة الإغلاق يجب أن تكون بعد الفتح',
          );
          return;
        }
      }

      final formattedTime = '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isOpenTime) {
          dayData.open = formattedTime;
        } else {
          dayData.close = formattedTime;
        }
      });
    }
  }
}
