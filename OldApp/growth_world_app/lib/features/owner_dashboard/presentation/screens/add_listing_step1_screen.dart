import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../controllers/add_listing_form_provider.dart';
import '../../../../features/categories/presentation/providers/categories_provider.dart';

class AddListingStep1Screen extends ConsumerStatefulWidget {
  const AddListingStep1Screen({super.key});

  @override
  ConsumerState<AddListingStep1Screen> createState() => _AddListingStep1ScreenState();
}

class _AddListingStep1ScreenState extends ConsumerState<AddListingStep1Screen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameArController;
  late TextEditingController _nameEnController;
  late TextEditingController _shortDescArController;
  late TextEditingController _shortDescEnController;
  late TextEditingController _descArController;
  late TextEditingController _descEnController;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    final state = ref.read(addListingFormProvider);
    _nameArController = TextEditingController(text: state.nameAr);
    _nameEnController = TextEditingController(text: state.nameEn);
    _shortDescArController = TextEditingController(text: state.shortDescAr);
    _shortDescEnController = TextEditingController(text: state.shortDescEn);
    _descArController = TextEditingController(text: state.descAr);
    _descEnController = TextEditingController(text: state.descEn);
    _selectedCategoryId = state.categoryId.isNotEmpty ? state.categoryId : null;
  }

  @override
  void dispose() {
    _nameArController.dispose();
    _nameEnController.dispose();
    _shortDescArController.dispose();
    _shortDescEnController.dispose();
    _descArController.dispose();
    _descEnController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_formKey.currentState!.validate()) {
      final currentState = ref.read(addListingFormProvider);
      final newState = currentState.clone()
        ..categoryId = _selectedCategoryId ?? ''
        ..nameAr = _nameArController.text
        ..nameEn = _nameEnController.text
        ..shortDescAr = _shortDescArController.text
        ..shortDescEn = _shortDescEnController.text
        ..descAr = _descArController.text
        ..descEn = _descEnController.text;
        
      ref.read(addListingFormProvider.notifier).updateState(newState);
      context.pushNamed('listing_editor_step2');
    }
  }

  Future<bool> _onWillPop() async {
    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: Text(tr('owner.cancelForm'), style: AppTypography.textXl),
        content: Text(
          tr('owner.cancelFormDesc'),
          style: AppTypography.textBase,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('common.no'), style: const TextStyle(color: Colors.white)),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(addListingFormProvider.notifier).reset();
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: Text(tr('common.yes'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return shouldPop ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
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
                currentStep: 1, 
                stepTitles: ['owner.basicInfo', 'owner.locationInfo', 'owner.contactInfo', 'owner.uploadImages']
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    Text(tr('owner.basicInfo'), style: AppTypography.text2xl),
                    const SizedBox(height: 24),
                    
                    ref.watch(categoriesProvider).when(
                      data: (categories) {
                        return DropdownButtonFormField<String>(
                          value: _selectedCategoryId,
                          dropdownColor: AppColors.cardBg,
                          decoration: InputDecoration(
                            hintText: tr('owner.selectCategory'),
                            hintStyle: const TextStyle(color: AppColors.textMuted),
                            filled: true,
                            fillColor: AppColors.cardBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          style: const TextStyle(color: Colors.white),
                          items: categories.map((cat) {
                            return DropdownMenuItem(
                              value: cat.id,
                              child: Text(cat.name),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedCategoryId = val;
                            });
                          },
                          validator: (value) => value == null ? tr('validation.required') : null,
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, stack) => Text('Error loading categories', style: TextStyle(color: Colors.red)),
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _nameArController,
                      hintText: tr('owner.nameAr'),
                      validator: (value) => value!.isEmpty ? tr('validation.required') : null,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _nameEnController,
                      hintText: tr('owner.nameEn'),
                      validator: (value) => value!.isEmpty ? tr('validation.required') : null,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _shortDescArController,
                      hintText: tr('owner.shortDescAr'),
                      validator: (value) => value!.isEmpty ? tr('validation.required') : null,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _shortDescEnController,
                      hintText: tr('owner.shortDescEn'),
                      validator: (value) => value!.isEmpty ? tr('validation.required') : null,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _descArController,
                      hintText: tr('owner.descAr'),
                      maxLines: 4,
                      validator: (value) => value!.isEmpty ? tr('validation.required') : null,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _descEnController,
                      hintText: tr('owner.descEn'),
                      maxLines: 4,
                      validator: (value) => value!.isEmpty ? tr('validation.required') : null,
                    ),
                    const SizedBox(height: 40),
                    
                    ElevatedButton(
                      onPressed: _nextStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: AppTypography.textXl,
                      ),
                      child: Text(tr('common.next')),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
