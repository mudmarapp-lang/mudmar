import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../di/locale_provider.dart';

class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () {
              if (!isAr) {
                ref.read(localeProvider.notifier).setLocale(context, const Locale('ar'));
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isAr ? AppColors.brand : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'AR',
                style: AppTypography.textSm.copyWith(
                  fontWeight: AppTypography.fontBold,
                  color: isAr ? AppColors.black : AppColors.textBody,
                ),
              ),
            ),
          ),
          Container(
            width: 1,
            height: 16,
            color: AppColors.borderSubtle,
          ),
          GestureDetector(
            onTap: () {
              if (isAr) {
                ref.read(localeProvider.notifier).setLocale(context, const Locale('en'));
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: !isAr ? AppColors.brand : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'EN',
                style: AppTypography.textSm.copyWith(
                  fontWeight: AppTypography.fontBold,
                  color: !isAr ? AppColors.black : AppColors.textBody,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
