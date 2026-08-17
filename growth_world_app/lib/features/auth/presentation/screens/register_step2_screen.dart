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

class RegisterStep2Screen extends ConsumerStatefulWidget {
  final String email;
  const RegisterStep2Screen({super.key, required this.email});

  @override
  ConsumerState<RegisterStep2Screen> createState() =>
      _RegisterStep2ScreenState();
}

class _RegisterStep2ScreenState extends ConsumerState<RegisterStep2Screen> {
  final _otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  void _handleVerify() async {
    if (!_formKey.currentState!.validate()) return;

    final otp = _otpController.text.trim();
    final success = await ref
        .read(authControllerProvider.notifier)
        .verifyOtp(widget.email, otp);
    if (success && mounted) {
      context.push('/register/account-type');
    } else if (mounted) {
      final error = ref.read(authControllerProvider).error;
      if (error != null) {
        SnackbarUtils.showError(context, error.toString());
      }
    }
  }

  void _handleResend() async {
    final success = await ref
        .read(authControllerProvider.notifier)
        .resendOtp(widget.email);
    if (success && mounted) {
      SnackbarUtils.showSuccess(context, 'Code resent!');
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr('auth.step2Title'),
                          textAlign: TextAlign.center,
                          style: AppTypography.text3xl.copyWith(
                            fontWeight: AppTypography.fontBlack,
                            color: AppColors.textHeading,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr(
                            'auth.otpSubtitle',
                          ).replaceAll('{{email}}', widget.email),
                          textAlign: TextAlign.center,
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 32),
                        const StepIndicator(currentStep: 2),
                        const SizedBox(height: 32),

                        Text(
                          tr('auth.otpTitle'),
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _otpController,
                          hintText: '123456',
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty)
                              return tr('errors.validationRequired');
                            if (value.trim().length < 4)
                              return tr('errors.validationInvalidCode');
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: _handleResend,
                            child: Text(
                              tr('auth.otpResend'),
                              style: AppTypography.textSm.copyWith(
                                color: AppColors.brand,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),
                        CustomButton(
                          text: context.locale.languageCode == 'ar'
                              ? 'التالي'
                              : 'Next',
                          isLoading: authState.isLoading,
                          onPressed: _handleVerify,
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
