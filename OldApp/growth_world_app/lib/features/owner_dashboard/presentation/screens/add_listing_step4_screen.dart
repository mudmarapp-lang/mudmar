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

class AddListingStep4Screen extends ConsumerStatefulWidget {
  const AddListingStep4Screen({super.key});

  @override
  ConsumerState<AddListingStep4Screen> createState() => _AddListingStep4ScreenState();
}

class _AddListingStep4ScreenState extends ConsumerState<AddListingStep4Screen> {
  final _formKey = GlobalKey<FormState>();
  
  List<PackageDraft> _packages = [];

  @override
  void initState() {
    super.initState();
    final state = ref.read(addListingFormProvider);
    _packages = List.from(state.packages);
  }

  void _showAddPackageSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddPackageBottomSheet(
        onSave: (pkg) {
          setState(() {
            _packages.add(pkg);
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _submitDraft() async {
    if (_packages.isEmpty) {
      SnackbarUtils.showError(context, tr('owner.requirePackage'));
      return;
    }

    final currentState = ref.read(addListingFormProvider);
    final newState = currentState.clone()..packages = _packages;
      
    ref.read(addListingFormProvider.notifier).updateState(newState);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    
    try {
      final repo = ref.read(ownerDashboardRepositoryProvider);
      final listingId = await ref.read(addListingFormProvider.notifier).submit(repo);
      
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // pop loading
        
        // Refresh the dashboard so it fetches the new listing smoothly when we return
        ref.read(ownerDashboardControllerProvider.notifier).refresh();
        
        context.pushReplacementNamed('listing_editor_images', pathParameters: {'id': listingId});
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // pop loading
        
        String errorMessage = '';
        if (e is DioException && e.response != null) {
          debugPrint('API Validation Error: ${e.response?.data}');
          final data = e.response?.data;
          if (data is Map) {
            if (data['error'] != null && data['error']['message'] != null) {
              errorMessage = data['error']['message'].toString();
            } else if (data['message'] != null) {
              errorMessage = data['message'].toString();
            }
          }
        }
        
        SnackbarUtils.showError(
          context,
          tr('owner.errorSubmitting') + (errorMessage.isNotEmpty ? ': $errorMessage' : ''),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('owner.addListing')),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.cardBg,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: StepIndicator(
              currentStep: 4,
              stepTitles: [
                'owner.basicInfo',
                'owner.mainBranchLocation',
                'owner.contactInfo',
                'owner.packages',
              ],
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(tr('owner.packages'), style: AppTypography.text2xl),
                      TextButton.icon(
                        onPressed: _showAddPackageSheet,
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(tr('owner.addPackage')),
                        style: TextButton.styleFrom(foregroundColor: AppColors.brand),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('owner.packagesDesc'),
                    style: AppTypography.textBase.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 24),
                  if (_packages.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Text(
                          tr('owner.noPackagesYet'),
                          style: AppTypography.textLg.copyWith(color: AppColors.textMuted),
                        ),
                      ),
                    )
                  else
                    ..._packages.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final pkg = entry.value;
                      return Card(
                        color: AppColors.cardBg,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          side: const BorderSide(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(pkg.nameAr, style: AppTypography.textXl.copyWith(fontWeight: FontWeight.bold)),
                          subtitle: Text('${pkg.price} SAR / ${pkg.duration}', style: AppTypography.textBase.copyWith(color: AppColors.textMuted)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              setState(() {
                                _packages.removeAt(idx);
                              });
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  const SizedBox(height: 40),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            // Go back to Step 3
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
                          child: Text(tr('owner.saveDraft')),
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

class _AddPackageBottomSheet extends StatefulWidget {
  final Function(PackageDraft) onSave;

  const _AddPackageBottomSheet({required this.onSave});

  @override
  State<_AddPackageBottomSheet> createState() => _AddPackageBottomSheetState();
}

class _AddPackageBottomSheetState extends State<_AddPackageBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameArCtrl = TextEditingController();
  final _nameEnCtrl = TextEditingController();
  final _descArCtrl = TextEditingController();
  final _descEnCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  
  String _selectedDuration = 'month';

  final List<String> _durations = ['day', 'week', 'month', 'quarter', 'year'];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('owner.addPackage'), style: AppTypography.text2xl.copyWith(fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _nameArCtrl,
                hintText: tr('owner.packageNameAr'),
                validator: (v) => v!.isEmpty ? tr('validation.required') : null,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _nameEnCtrl,
                hintText: tr('owner.packageNameEn'),
                validator: (v) => v!.isEmpty ? tr('validation.required') : null,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _descArCtrl,
                hintText: tr('owner.packageDescAr'),
                validator: (v) => v!.isEmpty ? tr('validation.required') : null,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _descEnCtrl,
                hintText: tr('owner.packageDescEn'),
                validator: (v) => v!.isEmpty ? tr('validation.required') : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: CustomTextField(
                      controller: _priceCtrl,
                      hintText: tr('owner.price'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v!.isEmpty) return tr('validation.required');
                        if (double.tryParse(v) == null) return tr('validation.invalidNumber');
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      value: _selectedDuration,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.cardBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      dropdownColor: AppColors.cardBg,
                      items: _durations.map((d) => DropdownMenuItem(
                        value: d,
                        child: Text(tr('listings.duration.$d'), style: const TextStyle(color: Colors.white)),
                      )).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedDuration = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    final pkg = PackageDraft()
                      ..nameAr = _nameArCtrl.text.trim()
                      ..nameEn = _nameEnCtrl.text.trim()
                      ..descAr = _descArCtrl.text.trim()
                      ..descEn = _descEnCtrl.text.trim()
                      ..price = double.parse(_priceCtrl.text)
                      ..duration = _selectedDuration;
                    widget.onSave(pkg);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(tr('common.save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
