import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../data/repositories/admin_repository.dart';
import '../providers/admin_providers.dart';

class AdminCreateListingScreen extends ConsumerStatefulWidget {
  final String? listingId;

  const AdminCreateListingScreen({super.key, this.listingId});

  @override
  ConsumerState<AdminCreateListingScreen> createState() =>
      _AdminCreateListingScreenState();
}

class _AdminCreateListingScreenState
    extends ConsumerState<AdminCreateListingScreen> {
  int _currentStep = 0;
  bool _isLoading = false;

  final _formKey = GlobalKey<FormState>();

  // Basic Info
  final _nameArController = TextEditingController();
  final _nameEnController = TextEditingController();
  final _descArController = TextEditingController();
  final _descEnController = TextEditingController();
  final _shortDescArController = TextEditingController();
  final _shortDescEnController = TextEditingController();
  String? _selectedCategoryId;
  final _ownerUserIdController = TextEditingController();

  // Location
  final _addressArController = TextEditingController();
  final _addressEnController = TextEditingController();
  final _cityArController = TextEditingController();
  final _cityEnController = TextEditingController();
  final _districtArController = TextEditingController();
  final _districtEnController = TextEditingController();
  final _googleMapsUrlController = TextEditingController();

  // Price & Discount
  final _discountPercentageController = TextEditingController();

  // Package
  final _packageNameArController = TextEditingController();
  final _packageNameEnController = TextEditingController();
  final _packagePriceController = TextEditingController();
  String _packageDuration = 'month';

  @override
  void initState() {
    super.initState();
    if (widget.listingId != null) {
      _loadListingData();
    }
  }

  Future<void> _loadListingData() async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      final data = await repo.getListingById(widget.listingId!);

      // Populate fields
      if (data['category'] != null) {
        _selectedCategoryId = data['category'] is Map
            ? data['category']['_id']
            : data['category'];
      }

      if (data['owner'] != null) {
        _ownerUserIdController.text = data['owner'] is Map
            ? data['owner']['_id'] ?? ''
            : data['owner'];
      }

      final name = data['name'] ?? {};
      _nameArController.text = name['ar'] ?? '';
      _nameEnController.text = name['en'] ?? '';

      final shortDesc = data['shortDescription'] ?? {};
      _shortDescArController.text = shortDesc['ar'] ?? '';
      _shortDescEnController.text = shortDesc['en'] ?? '';

      final desc = data['description'] ?? {};
      _descArController.text = desc['ar'] ?? '';
      _descEnController.text = desc['en'] ?? '';

      final location = data['location'] ?? {};
      _googleMapsUrlController.text = location['googleMapsUrl'] ?? '';

      final city = location['city'] ?? {};
      _cityArController.text = city['ar'] ?? '';
      _cityEnController.text = city['en'] ?? '';

      final dist = location['district'] ?? {};
      _districtArController.text = dist['ar'] ?? '';
      _districtEnController.text = dist['en'] ?? '';

      final addr = location['address'] ?? {};
      _addressArController.text = addr['ar'] ?? '';
      _addressEnController.text = addr['en'] ?? '';

      final packages = data['packages'];
      if (packages is List && packages.isNotEmpty) {
        final pkg = packages.first;
        final pkgName = pkg['name'] ?? {};
        _packageNameArController.text = pkgName['ar'] ?? '';
        _packageNameEnController.text = pkgName['en'] ?? '';
        _packagePriceController.text = pkg['price']?.toString() ?? '';
        _packageDuration = pkg['duration'] ?? 'month';
      }

      final discount = data['discountPercentage'];
      if (discount != null) {
        _discountPercentageController.text = discount.toString();
      }
    } catch (e) {
      debugPrint('Load Listing Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameArController.dispose();
    _nameEnController.dispose();
    _descArController.dispose();
    _descEnController.dispose();
    _shortDescArController.dispose();
    _shortDescEnController.dispose();
    _ownerUserIdController.dispose();
    _addressArController.dispose();
    _addressEnController.dispose();
    _cityArController.dispose();
    _cityEnController.dispose();
    _districtArController.dispose();
    _districtEnController.dispose();
    _googleMapsUrlController.dispose();
    _packageNameArController.dispose();
    _packageNameEnController.dispose();
    _packagePriceController.dispose();
    _discountPercentageController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) {
      SnackbarUtils.showError(
        context,
        tr('dashboard.completeStepFields') ??
            'Please complete all required fields',
      );
      return;
    }
    if (_selectedCategoryId == null) {
      SnackbarUtils.showError(
        context,
        tr('common.validationRequired') ?? 'Please select a category',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final data = {
        'category': _selectedCategoryId,
        if (_ownerUserIdController.text.trim().isNotEmpty)
          'ownerUserId': _ownerUserIdController.text.trim(),
        'name': {
          'ar': _nameArController.text.trim(),
          'en': _nameEnController.text.trim(),
        },
        'description': {
          'ar': _descArController.text.trim(),
          'en': _descEnController.text.trim(),
        },
        'shortDescription': {
          'ar': _shortDescArController.text.trim(),
          'en': _shortDescEnController.text.trim(),
        },
        'location': {
          'address': {
            'ar': _addressArController.text.trim(),
            'en': _addressEnController.text.trim(),
          },
          'city': {
            'ar': _cityArController.text.trim(),
            'en': _cityEnController.text.trim(),
          },
          'district': {
            'ar': _districtArController.text.trim(),
            'en': _districtEnController.text.trim(),
          },
          'googleMapsUrl': _googleMapsUrlController.text.trim(),
        },
        'packages': [
          {
            'name': {
              'ar': _packageNameArController.text.trim(),
              'en': _packageNameEnController.text.trim(),
            },
            'description': {
              'ar': _packageNameArController.text.trim(),
              'en': _packageNameEnController.text.trim(),
            },
            'price': double.tryParse(_packagePriceController.text.trim()) ?? 0,
            'duration': _packageDuration,
          },
        ],
        if (_discountPercentageController.text.trim().isNotEmpty)
          'discountPercentage': int.tryParse(_discountPercentageController.text.trim()) ?? 0,
        'status': 'active', // default for admin
      };

      final repo = ref.read(adminRepositoryProvider);
      if (widget.listingId != null) {
        await repo.patchListing(widget.listingId!, data);
      } else {
        await repo.createListing(data);
      }
      ref.invalidate(adminListingsProvider);

      if (mounted) {
        SnackbarUtils.showSuccess(
          context,
          widget.listingId != null
              ? 'Listing updated successfully!'
              : 'Listing created successfully!',
        );
        context.pop();
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('--- DioException ---');
        debugPrint('Status Code: ${e.response?.statusCode}');
        debugPrint('Response Data: ${e.response?.data}');
        debugPrint('--------------------');
      }
      if (mounted) {
        final errorMsg = e.response?.data['error']?['message'] ?? e.message;
        SnackbarUtils.showError(
          context,
          tr('common.error') + ': ' + errorMsg.toString(),
        );
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('--- Unknown Exception ---');
        debugPrint(e.toString());
        debugPrint(st.toString());
        debugPrint('-------------------------');
      }
      if (mounted) {
        SnackbarUtils.showError(context, tr('common.error'));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool required = true,
    int maxLines = 1, 
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0, top: 15),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textMuted),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
        ),
        validator: required
            ? (v) => v == null || v.isEmpty
                  ? tr('common.validationRequired')
                  : null
            : null,
      ),
    );
  }

  List<Step> _buildSteps() {
    final categoriesState = ref.watch(adminCategoriesProvider);

    return [
      Step(
        title: Text(
          tr('dashboard.step1'),
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          children: [
            SizedBox(height: 20),
            categoriesState.when(
              data: (categories) => DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                dropdownColor: AppColors.cardBg,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: tr('listings.category'),
                  labelStyle: const TextStyle(color: AppColors.textMuted),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: categories
                    .map(
                      (c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.nameEn)),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedCategoryId = val),
              ),
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text(
                tr('common.error'),
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              'Owner User ID (Optional)',
              _ownerUserIdController,
              required: false,
            ),
            _buildTextField(tr('dashboard.nameAr'), _nameArController),
            _buildTextField(tr('dashboard.nameEn'), _nameEnController),
            _buildTextField(
              tr('dashboard.shortDescAr'),
              _shortDescArController,
            ),
            _buildTextField(
              tr('dashboard.shortDescEn'),
              _shortDescEnController,
            ),
            _buildTextField(
              tr('dashboard.descriptionAr'),
              _descArController,
              maxLines: 3,
            ),
            _buildTextField(
              tr('dashboard.descriptionEn'),
              _descEnController,
              maxLines: 3,
            ),
          ],
        ),
        isActive: _currentStep >= 0,
      ),
      Step(
        title: Text(
          tr('dashboard.step2'),
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          children: [
            _buildTextField(
              tr('dashboard.googleMapsUrl'),
              _googleMapsUrlController,
              required: true,
            ),
            _buildTextField(tr('dashboard.cityAr'), _cityArController),
            _buildTextField(tr('dashboard.cityEn'), _cityEnController),
            _buildTextField(tr('dashboard.districtAr'), _districtArController),
            _buildTextField(tr('dashboard.districtEn'), _districtEnController),
            _buildTextField(tr('dashboard.addressAr'), _addressArController),
            _buildTextField(tr('dashboard.addressEn'), _addressEnController),
          ],
        ),
        isActive: _currentStep >= 1,
      ),
      Step(
        title: Text(
          tr('dashboard.step5'),
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          children: [
            _buildTextField(
              tr('dashboard.packageNameAr'),
              _packageNameArController,
            ),
            _buildTextField(
              tr('dashboard.packageNameEn'),
              _packageNameEnController,
            ),
            _buildTextField(tr('common.price'), _packagePriceController),
            DropdownButtonFormField<String>(
              value: _packageDuration,
              dropdownColor: AppColors.cardBg,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: tr('common.duration'),
                labelStyle: const TextStyle(color: AppColors.textMuted),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: ['day', 'week', 'month', 'quarter', 'year']
                  .map(
                    (d) => DropdownMenuItem(
                      value: d,
                      child: Text(tr('common.$d')),
                    ),
                  )
                  .toList(),
              onChanged: (val) =>
                  setState(() => _packageDuration = val ?? 'month'),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              tr('dashboard.discountPercentage') == 'dashboard.discountPercentage'
                  ? 'نسبة الخصم (%)' // Fallback
                  : tr('dashboard.discountPercentage'),
              _discountPercentageController,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        isActive: _currentStep >= 2,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(
          tr('dashboard.addListing'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.cardBg,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: Theme(
                data: Theme.of(context).copyWith(
                  canvasColor: AppColors.pageBg,
                  colorScheme: const ColorScheme.dark(
                    primary: AppColors.brand,
                    background: AppColors.pageBg,
                  ),
                ),
                child: Stepper(
                  connectorColor: WidgetStateColor.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.brand;
                    }
                    return AppColors.textMuted;
                  }),
                  onStepTapped: (step) => setState(() => _currentStep = step),
                  currentStep: _currentStep,
                  onStepContinue: () {
                    if (_currentStep < _buildSteps().length - 1) {
                      setState(() => _currentStep++);
                    } else {
                      _submit();
                    }
                  },
                  onStepCancel: () {
                    if (_currentStep > 0) {
                      setState(() => _currentStep--);
                    } else {
                      context.pop();
                    }
                  },
                  controlsBuilder: (context, details) {
                    final isLastStep = _currentStep == _buildSteps().length - 1;
                    return Padding(
                      padding: const EdgeInsets.only(top: 16.0),
                      child: Row(
                        children: [
                          ElevatedButton(
                            onPressed: details.onStepContinue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brand,
                              foregroundColor: Colors.black,
                            ),
                            child: Text(
                              isLastStep
                                  ? tr('common.submit')
                                  : tr('dashboard.next'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          if (_currentStep > 0)
                            TextButton(
                              onPressed: details.onStepCancel,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textMuted,
                              ),
                              child: Text(tr('dashboard.back')),
                            ),
                        ],
                      ),
                    );
                  },
                  steps: _buildSteps(),
                ),
              ),
            ),
    );
  }
}
