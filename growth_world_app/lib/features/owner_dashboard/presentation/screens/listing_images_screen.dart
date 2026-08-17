import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../../data/repositories/owner_dashboard_repository.dart';
import '../controllers/owner_dashboard_controller.dart';
import '../controllers/add_listing_form_provider.dart';
import '../../../admin/data/repositories/admin_repository.dart';

class ListingImagesScreen extends ConsumerStatefulWidget {
  final String listingId;
  final bool isAdmin;

  const ListingImagesScreen({super.key, required this.listingId, this.isAdmin = false});

  @override
  ConsumerState<ListingImagesScreen> createState() => _ListingImagesScreenState();
}

class _ListingImagesScreenState extends ConsumerState<ListingImagesScreen> {
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  List<Map<String, dynamic>> _existingImages = [];
  bool _isLoading = true;
  int _mainImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadExistingImages();
  }

  Future<void> _loadExistingImages() async {
    try {
      Map<String, dynamic> data;
      if (widget.isAdmin) {
        data = await ref.read(adminRepositoryProvider).getListingById(widget.listingId);
      } else {
        data = await ref.read(ownerDashboardRepositoryProvider).getListingById(widget.listingId);
      }
      
      if (data['images'] != null) {
        setState(() {
          _existingImages = List<Map<String, dynamic>>.from(data['images']);
          for (int i = 0; i < _existingImages.length; i++) {
            if (_existingImages[i]['isMain'] == true) {
              _mainImageIndex = i;
              break;
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Failed to load images: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        imageQuality: 80,
      );
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images);
        });
      }
    } catch (e) {
      if (context.mounted) {
        SnackbarUtils.showError(context, '${tr('owner.pickImageError')}: $e');
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      if (index < _existingImages.length) {
        _existingImages.removeAt(index);
      } else {
        _selectedImages.removeAt(index - _existingImages.length);
      }
      if (_mainImageIndex == index) {
        _mainImageIndex = 0;
      } else if (_mainImageIndex > index) {
        _mainImageIndex--;
      }
    });
  }

  Future<void> _submit() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    
    try {
      List<Map<String, dynamic>> finalImages = List.from(_existingImages);
      
      if (widget.isAdmin) {
        final adminRepo = ref.read(adminRepositoryProvider);
        for (int i = 0; i < _selectedImages.length; i++) {
          final image = _selectedImages[i];
          final uploaded = await adminRepo.uploadListingImage(image);
          finalImages.add(uploaded);
        }
        
        // Re-assign order and isMain
        for (int i = 0; i < finalImages.length; i++) {
          finalImages[i]['isMain'] = (i == _mainImageIndex);
          finalImages[i]['order'] = i;
        }

        await adminRepo.patchListing(widget.listingId, {
          'images': finalImages,
        });
      } else {
        final repo = ref.read(ownerDashboardRepositoryProvider);
        for (int i = 0; i < _selectedImages.length; i++) {
          final image = _selectedImages[i];
          final uploaded = await repo.uploadListingImage(image);
          finalImages.add(uploaded);
        }
        
        // Re-assign order and isMain
        for (int i = 0; i < finalImages.length; i++) {
          finalImages[i]['isMain'] = (i == _mainImageIndex);
          finalImages[i]['order'] = i;
        }

        await repo.updateListing(widget.listingId, {
          'images': finalImages,
          'status': 'pending', // Send for review
        });
        
        // Refresh the dashboard so it shows the new status and images smoothly
        ref.read(ownerDashboardControllerProvider.notifier).refresh();
      }
      
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // pop loading
        
        if (widget.isAdmin) {
          SnackbarUtils.showSuccess(context, tr('common.success'));
          context.go('/admin/content?tab=listings');
        } else {
          final isEdit = ref.read(addListingFormProvider).id != null;
          SnackbarUtils.showSuccess(context, isEdit ? tr('dashboard.listingPendingAfterEdit') : tr('dashboard.listingSubmitted'));
          
          // Reset provider
          ref.read(addListingFormProvider.notifier).reset();
          
          context.go('/owner/listings');
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // pop loading
        SnackbarUtils.showError(context, '${tr('owner.uploadError')}: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('owner.uploadImages'), style: AppTypography.textXl),
        backgroundColor: AppColors.pageBg,
        elevation: 0,
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: StepIndicator(
              currentStep: 4, 
              stepTitles: ['owner.basicInfo', 'owner.locationInfo', 'owner.contactInfo', 'owner.uploadImages']
            ),
          ),
          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                Text(tr('owner.listingImages'), style: AppTypography.text2xl),
                const SizedBox(height: 8),
                Text(
                  tr('owner.imagesDesc'),
                  style: AppTypography.textBase.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 24),
                
                // Upload Button Area
                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.brand.withOpacity(0.5),
                        width: 2,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_upload_outlined, size: 48, color: AppColors.brand),
                        const SizedBox(height: 16),
                        Text(
                          tr('owner.tapToUpload'),
                          style: AppTypography.textLg.copyWith(color: AppColors.brand),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Image Grid
                if (_existingImages.isNotEmpty || _selectedImages.isNotEmpty)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: _existingImages.length + _selectedImages.length,
                    itemBuilder: (context, index) {
                      final isExisting = index < _existingImages.length;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _mainImageIndex = index;
                          });
                        },
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.grey[800],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: index == _mainImageIndex ? AppColors.brand : Colors.transparent,
                                  width: index == _mainImageIndex ? 2 : 0,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: isExisting
                                    ? Image.network(
                                        _existingImages[index]['url'] ?? '',
                                        width: double.infinity,
                                        height: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image),
                                      )
                                    : (kIsWeb
                                        ? Image.network(
                                            _selectedImages[index - _existingImages.length].path,
                                            width: double.infinity,
                                            height: double.infinity,
                                            fit: BoxFit.cover,
                                          )
                                        : Image.file(
                                            File(_selectedImages[index - _existingImages.length].path),
                                            width: double.infinity,
                                            height: double.infinity,
                                            fit: BoxFit.cover,
                                          )),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _removeImage(index),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                                ),
                              ),
                            ),
                            if (index == _mainImageIndex)
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  decoration: const BoxDecoration(
                                    color: AppColors.brand,
                                    borderRadius: BorderRadius.only(
                                      bottomLeft: Radius.circular(6),
                                      bottomRight: Radius.circular(6),
                                    ),
                                  ),
                                  child: Text(
                                    tr('owner.coverPhoto'),
                                    textAlign: TextAlign.center,
                                    style: AppTypography.textXs.copyWith(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  
                const SizedBox(height: 40),
                
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          // Draft is already saved, user can safely go to dashboard
                          context.go('/owner');
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Colors.grey),
                        ),
                        child: Text(tr('owner.saveForLater'), style: const TextStyle(color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _selectedImages.isEmpty ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brand,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          textStyle: AppTypography.textXl,
                          disabledBackgroundColor: AppColors.brand.withOpacity(0.3),
                        ),
                        child: Text(tr('owner.publish')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
