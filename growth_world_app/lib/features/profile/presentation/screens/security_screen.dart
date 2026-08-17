import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:Mudmar_app/core/di/auth_state_provider.dart';
import 'package:Mudmar_app/core/widgets/custom_button.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();
  final _confirmPwdCtrl = TextEditingController();
  bool _isLoading = false;

  bool _obscureCurrentPwd = true;
  bool _obscureNewPwd = true;
  bool _obscureConfirmPwd = true;

  @override
  void dispose() {
    _currentPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmPwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final success = await ref
        .read(authControllerProvider.notifier)
        .changePassword({
          'currentPassword': _currentPwdCtrl.text,
          'newPassword': _newPwdCtrl.text,
          'confirmNewPassword': _confirmPwdCtrl.text,
        });

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (success) {
        SnackbarUtils.showSuccess(context, tr('profile.passwordChanged'));
        // Backend handles logout on password change, or we just log them out manually
        // We will just call logout
        await ref.read(authControllerProvider.notifier).logout();
        ref.invalidate(authStateProvider);
        if (mounted) context.goNamed('login');
      } else {
        final errorMsg = ref.read(authControllerProvider).error?.toString();
        SnackbarUtils.showError(context, errorMsg ?? tr('profile.updateError'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('profile.security')),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('profile.changePassword'),
                  style: AppTypography.text2xl.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('profile.securityDesc'),
                  style: AppTypography.textSm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 32),
                CustomTextField(
                  controller: _currentPwdCtrl,
                  hintText: tr('profile.currentPassword'),
                  obscureText: _obscureCurrentPwd,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureCurrentPwd
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureCurrentPwd = !_obscureCurrentPwd;
                      });
                    },
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return tr('auth.fieldRequired');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _newPwdCtrl,
                  hintText: tr('profile.newPassword'),
                  obscureText: _obscureNewPwd,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureNewPwd ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureNewPwd = !_obscureNewPwd;
                      });
                    },
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return tr('auth.fieldRequired');
                    }
                    if (val.length < 8) {
                      return tr('auth.passwordTooShort');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _confirmPwdCtrl,
                  hintText: tr('profile.confirmNewPassword'),
                  obscureText: _obscureConfirmPwd,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPwd
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPwd = !_obscureConfirmPwd;
                      });
                    },
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return tr('auth.fieldRequired');
                    }
                    if (val != _newPwdCtrl.text) {
                      return tr('auth.passwordsDoNotMatch');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 48),
                CustomButton(
                  text: tr('profile.changePassword'),
                  onPressed: _isLoading ? () {} : _changePassword,
                  isLoading: _isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
