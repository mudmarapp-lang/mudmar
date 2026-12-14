import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/auth_state_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class NotificationPrefsBottomSheet extends ConsumerStatefulWidget {
  const NotificationPrefsBottomSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const NotificationPrefsBottomSheet(),
    );
  }

  @override
  ConsumerState<NotificationPrefsBottomSheet> createState() =>
      _NotificationPrefsBottomSheetState();
}

class _NotificationPrefsBottomSheetState
    extends ConsumerState<NotificationPrefsBottomSheet> {
  bool _email = true;
  bool _inApp = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authStateProvider).user;
      final prefs = user?.preferences?.notifications;
      if (prefs != null) {
        setState(() {
          _email = prefs.email;
          _inApp = prefs.inApp;
        });
      }
    });
  }

  void _updatePreference(bool isEmail, bool val) {
    setState(() {
      if (isEmail) {
        _email = val;
      } else {
        _inApp = val;
      }
    });

    // Save in background
    ref.read(authControllerProvider.notifier).updatePreferences({
      'notifications': {
        'email': _email,
        'inApp': _inApp,
      },
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              tr('profile.notificationPrefs'),
              style: AppTypography.textXl.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('profile.notificationPrefsDesc'),
              style: AppTypography.textSm.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            Material(
              color: AppColors.pageBg,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white.withOpacity(0.05)),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    value: _email,
                    onChanged: (val) => _updatePreference(true, val),
                    title: Text(
                      tr('profile.notifyByEmail'),
                      style: AppTypography.textBase.copyWith(color: Colors.white),
                    ),
                    activeColor: AppColors.brand,
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  SwitchListTile(
                    value: _inApp,
                    onChanged: (val) => _updatePreference(false, val),
                    title: Text(
                      tr('profile.notifyInApp'),
                      style: AppTypography.textBase.copyWith(color: Colors.white),
                    ),
                    activeColor: AppColors.brand,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
