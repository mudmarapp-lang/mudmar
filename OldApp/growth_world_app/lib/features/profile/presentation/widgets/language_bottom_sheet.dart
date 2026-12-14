import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/di/locale_provider.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class LanguageBottomSheet extends ConsumerWidget {
  const LanguageBottomSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const LanguageBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = context.locale.languageCode;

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
              tr('profile.language'),
              style: AppTypography.textXl.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('profile.languagePreference'),
              style: AppTypography.textSm.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            _buildLanguageOption(
              context,
              ref,
              title: tr('profile.languageEnglish'),
              langCode: 'en',
              isSelected: currentLocale == 'en',
            ),
            const SizedBox(height: 12),
            _buildLanguageOption(
              context,
              ref,
              title: tr('profile.languageArabic'),
              langCode: 'ar',
              isSelected: currentLocale == 'ar',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageOption(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String langCode,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () async {
        // Change local locale immediately
        await context.setLocale(Locale(langCode));
        ref.read(localeProvider.notifier).init(Locale(langCode));
        
        // Close bottom sheet
        if (context.mounted) {
          context.pop();
        }

        // Update preferences on backend in the background
        ref.read(authControllerProvider.notifier).updatePreferences({
          'language': langCode,
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.brand.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.brand : Colors.white12,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTypography.textBase.copyWith(
                  color: isSelected ? AppColors.brand : Colors.white,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.brand, size: 20),
          ],
        ),
      ),
    );
  }
}
