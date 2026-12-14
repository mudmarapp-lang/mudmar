import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/language_toggle.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../controllers/auth_controller.dart';

class RegisterStep1Screen extends ConsumerStatefulWidget {
  const RegisterStep1Screen({super.key});

  @override
  ConsumerState<RegisterStep1Screen> createState() =>
      _RegisterStep1ScreenState();
}

class _RegisterStep1ScreenState extends ConsumerState<RegisterStep1Screen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleNext() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'firstName': _firstNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'password': _passwordController.text,
      'confirmPassword': _confirmPasswordController.text,
    };

    final success = await ref
        .read(authControllerProvider.notifier)
        .registerUser(data);
    if (success && mounted) {
      context.push('/register/verify', extra: data['email']);
    } else if (mounted) {
      final error = ref.read(authControllerProvider).error;
      if (error != null) {
        SnackbarUtils.showError(context, error.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLocale = context.locale;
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr('auth.registerTitle'),
                          textAlign: TextAlign.center,
                          style: AppTypography.text3xl.copyWith(
                            fontWeight: AppTypography.fontBlack,
                            color: AppColors.textHeading,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('auth.registerSubtitle'),
                          textAlign: TextAlign.center,
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 32),
                        const StepIndicator(currentStep: 1),
                        const SizedBox(height: 32),

                        Text(
                          tr('auth.firstName'),
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _firstNameController,
                          hintText: tr('auth.firstName'),
                          validator: (value) => (value?.trim().isEmpty ?? true)
                              ? tr('errors.validationRequired')
                              : null,
                        ),
                        const SizedBox(height: 16),

                        Text(
                          tr('auth.lastName'),
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _lastNameController,
                          hintText: tr('auth.lastName'),
                          validator: (value) => (value?.trim().isEmpty ?? true)
                              ? tr('errors.validationRequired')
                              : null,
                        ),
                        const SizedBox(height: 16),

                        Text(
                          tr('auth.email'),
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _emailController,
                          hintText: tr('auth.email'),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty)
                              return tr('errors.validationRequired');
                            if (!RegExp(
                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$',
                            ).hasMatch(value.trim()))
                              return tr('errors.validationEmail');
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        Text(
                          tr('auth.phone'),
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _phoneController,
                          hintText: tr('auth.phone'),
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),

                        Text(
                          tr('auth.password'),
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _passwordController,
                          hintText: tr('auth.password'),
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: AppColors.textMuted,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty)
                              return tr('errors.validationRequired');
                            if (value.length < 8)
                              return tr('errors.validationPasswordLength');
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        Text(
                          tr('auth.confirmPassword'),
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _confirmPasswordController,
                          hintText: tr('auth.confirmPassword'),
                          obscureText: _obscureConfirmPassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: AppColors.textMuted,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirmPassword =
                                  !_obscureConfirmPassword,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty)
                              return tr('errors.validationRequired');
                            if (value != _passwordController.text)
                              return tr('errors.validationPasswordsMatch');
                            return null;
                          },
                        ),

                        const SizedBox(height: 32),
                        CustomButton(
                          text: context.locale.languageCode == 'ar'
                              ? 'التالي'
                              : 'Next',
                          isLoading: authState.isLoading,
                          onPressed: _handleNext,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              tr('auth.alreadyHaveAccount'),
                              style: AppTypography.textSm.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () => context.go('/login'),
                              child: Text(
                                tr('auth.loginLink'),
                                style: AppTypography.textSm.copyWith(
                                  color: AppColors.brand,
                                  fontWeight: AppTypography.fontSemiBold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
}
