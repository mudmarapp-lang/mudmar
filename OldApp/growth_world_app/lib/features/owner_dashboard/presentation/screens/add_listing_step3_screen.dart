import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../controllers/add_listing_form_provider.dart';
import '../../data/repositories/owner_dashboard_repository.dart';
import '../controllers/owner_dashboard_controller.dart';

class AddListingStep3Screen extends ConsumerStatefulWidget {
  const AddListingStep3Screen({super.key});

  @override
  ConsumerState<AddListingStep3Screen> createState() => _AddListingStep3ScreenState();
}

class _AddListingStep3ScreenState extends ConsumerState<AddListingStep3Screen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _phoneController;
  late TextEditingController _whatsappController;
  
  // Keys match backend AMENITY_KEYS enum
  final Map<String, String> _availableAmenities = {
    'wifi': 'WiFi',
    'parking': 'Parking',
    'shower': 'Showers',
    'locker': 'Lockers',
    'sauna': 'Sauna',
    'pool': 'Pool',
    'personal_trainer': 'Personal Training'
  };
  
  List<String> _selectedAmenities = [];

  @override
  void initState() {
    super.initState();
    final state = ref.read(addListingFormProvider);
    _phoneController = TextEditingController(text: state.phone);
    _whatsappController = TextEditingController(text: state.whatsapp);
    _selectedAmenities = List.from(state.amenities);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  void _submitDraft() {
    if (_formKey.currentState!.validate()) {
      final currentState = ref.read(addListingFormProvider);
      final newState = currentState.clone()
        ..phone = _phoneController.text
        ..whatsapp = _whatsappController.text
        ..amenities = _selectedAmenities;
        
      ref.read(addListingFormProvider.notifier).updateState(newState);
      context.pushNamed('listing_editor_step4');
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
              currentStep: 3, 
              stepTitles: ['owner.basicInfo', 'owner.locationInfo', 'owner.contactInfo', 'owner.uploadImages']
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  Text(tr('owner.contactInfo'), style: AppTypography.text2xl),
                  const SizedBox(height: 24),
                  
                  CustomTextField(
                    controller: _phoneController,
                    hintText: tr('owner.phone'),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) return tr('validation.required');
                      if (!RegExp(r'^\+?[0-9]+$').hasMatch(value)) return tr('validation.invalidPhone');
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  CustomTextField(
                    controller: _whatsappController,
                    hintText: tr('owner.whatsapp'),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) return tr('validation.required');
                      if (!RegExp(r'^\+?[0-9]+$').hasMatch(value)) return tr('validation.invalidPhone');
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  
                  Text(tr('owner.amenities'), style: AppTypography.text2xl),
                  const SizedBox(height: 16),
                  
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: _availableAmenities.entries.map((entry) {
                      final amenityKey = entry.key;
                      final amenityLabel = entry.value;
                      final isSelected = _selectedAmenities.contains(amenityKey);
                      return FilterChip(
                        label: Text(amenityLabel),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedAmenities.add(amenityKey);
                            } else {
                              _selectedAmenities.remove(amenityKey);
                            }
                          });
                        },
                        selectedColor: AppColors.brand,
                        checkmarkColor: Colors.black,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.black : Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        backgroundColor: AppColors.cardBg,
                        side: BorderSide(color: isSelected ? AppColors.brand : AppColors.cardBorder),
                      );
                    }).toList(),
                  ),
                  
                  // NOTE: Package creation is omitted for MVP to simplify, 
                  // or it can be a separate screen later.
                  
                  const SizedBox(height: 40),
                  
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            final currentState = ref.read(addListingFormProvider);
                            final newState = currentState.clone()
                              ..phone = _phoneController.text
                              ..whatsapp = _whatsappController.text
                              ..amenities = _selectedAmenities;
                            ref.read(addListingFormProvider.notifier).updateState(newState);
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: AppColors.brand),
                          ),
                          child: Text(tr('common.back'), style: const TextStyle(color: AppColors.brand)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _submitDraft,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brand,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: AppTypography.textXl,
                          ),
                          child: Text(tr('auth.next')),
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
}
