import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/auth_state_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/custom_textfield.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _phoneController;
  String _selectedRole = 'user';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).user;
    _firstNameController = TextEditingController(text: user?.firstName ?? '');
    _lastNameController = TextEditingController(text: user?.lastName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');

    // Normalize legacy 'gym_owner' role to 'owner' for the dropdown
    _selectedRole = (user?.role == 'gym_owner')
        ? 'owner'
        : (user?.role ?? 'user');
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final authState = ref.read(authStateProvider);
    final user = authState.user;

    final Map<String, dynamic> updateData = {};
    if (_firstNameController.text != user?.firstName) {
      updateData['firstName'] = _firstNameController.text;
    }
    if (_lastNameController.text != user?.lastName) {
      updateData['lastName'] = _lastNameController.text;
    }
    if (_phoneController.text != user?.phone) {
      updateData['phone'] = _phoneController.text;
    }

    bool success = true;

    // Update Profile details if changed
    if (updateData.isNotEmpty) {
      success = await ref
          .read(authControllerProvider.notifier)
          .updateProfile(updateData);
    }

    // Update Account Type if changed
    if (success && _selectedRole != user?.role) {
      success = await ref
          .read(authControllerProvider.notifier)
          .setAccountType(_selectedRole);
    }

    setState(() {
      _isLoading = false;
    });

    if (success && mounted) {
      SnackbarUtils.showSuccess(context, tr('profile.updateSuccess'));
      Future.delayed(const Duration(milliseconds: 50), () {
        context.pop();
      });
    } else {
      if (mounted) {
        SnackbarUtils.showError(context, tr('profile.updateError'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(title: Text(tr('profile.editProfile'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _firstNameController,
                hintText: tr('profile.firstName'),
                validator: (val) =>
                    val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _lastNameController,
                hintText: tr('profile.lastName'),
                validator: (val) =>
                    val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _phoneController,
                hintText: tr('profile.phoneNumber'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 24),
              Text(
                tr('profile.userRole'),
                style: AppTypography.textSm.copyWith(
                  fontWeight: AppTypography.fontBold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedRole,
                    isExpanded: true,
                    dropdownColor: AppColors.cardBg,
                    style: AppTypography.textBase.copyWith(color: Colors.white),
                    items: [
                      DropdownMenuItem(
                        value: 'user',
                        child: Text(tr('profile.userRoleNormal')),
                      ),
                      DropdownMenuItem(
                        value: 'owner',
                        child: Text(tr('profile.userRoleOwner')),
                      ),
                      if (_selectedRole == 'admin' ||
                          _selectedRole == 'super_admin')
                        DropdownMenuItem(
                          value: _selectedRole,
                          child: Text(
                            _selectedRole == 'super_admin'
                                ? 'Super Admin'
                                : 'Admin',
                          ),
                        ),
                    ],
                    onChanged:
                        (_selectedRole == 'admin' ||
                            _selectedRole == 'super_admin')
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() {
                                _selectedRole = val;
                              });
                            }
                          },
                  ),
                ),
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: _isLoading ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : Text(
                        tr('profile.saveChanges'),
                        style: AppTypography.textBase.copyWith(
                          fontWeight: AppTypography.fontBold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
