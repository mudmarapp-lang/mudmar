import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/language_toggle.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../controllers/auth_controller.dart';

class RegisterStep3Screen extends ConsumerStatefulWidget {
  const RegisterStep3Screen({super.key});

  @override
  ConsumerState<RegisterStep3Screen> createState() =>
      _RegisterStep3ScreenState();
}

class _RegisterStep3ScreenState extends ConsumerState<RegisterStep3Screen> {
  String _selectedRole = 'user'; // Default

  void _handleComplete() async {
    final success = await ref
        .read(authControllerProvider.notifier)
        .setAccountType(_selectedRole);
    if (success && mounted) {
      context.go('/');
    } else if (mounted) {
      final error = ref.read(authControllerProvider).error;
      if (error != null) {
        SnackbarUtils.showError(context, error.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tr('auth.step3Title'),
                        textAlign: TextAlign.center,
                        style: AppTypography.text3xl.copyWith(
                          fontWeight: AppTypography.fontBlack,
                          color: AppColors.textHeading,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr('auth.step3Hint'),
                        textAlign: TextAlign.center,
                        style: AppTypography.textSm.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 32),
                      const StepIndicator(currentStep: 3),
                      const SizedBox(height: 32),

                      _buildRoleCard(
                        role: 'user',
                        title: tr('auth.roleUser'),
                        description: tr('auth.roleUserDesc'),
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 16),
                      _buildRoleCard(
                        role: 'owner',
                        title: tr('auth.roleGymOwner'),
                        description: tr('auth.roleGymOwnerDesc'),
                        icon: Icons.business_outlined,
                      ),

                      const SizedBox(height: 32),
                      CustomButton(
                        text: context.locale.languageCode == 'ar'
                            ? 'إكمال التسجيل'
                            : 'Complete Registration',
                        isLoading: authState.isLoading,
                        onPressed: _handleComplete,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: LanguageToggle(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String role,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == role;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brand.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.brand : AppColors.borderSubtle,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.brand : AppColors.textMuted,
              size: 32,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.textLg.copyWith(
                      color: isSelected
                          ? AppColors.brand
                          : AppColors.textHeading,
                      fontWeight: AppTypography.fontBold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: AppTypography.textSm.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.brand),
          ],
        ),
      ),
    );
  }
}
