import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onAction;
  final String? actionText;
  final double? height;
  final bool isCompact;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onAction,
    this.actionText,
    this.height,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(isCompact ? 16.0 : 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(isCompact ? 12 : 24),
                decoration: const BoxDecoration(
                  color: AppColors.brandMuted,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: isCompact ? 24 : 48,
                  color: AppColors.brand,
                ),
              ),
              SizedBox(height: isCompact ? 12 : 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: (isCompact ? AppTypography.textBase : AppTypography.textXl).copyWith(
                  fontWeight: AppTypography.fontBold,
                  color: AppColors.textHeading,
                ),
              ),
              if (!isCompact || subtitle.isNotEmpty) ...[
                SizedBox(height: isCompact ? 4 : 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.textSm.copyWith(
                    color: AppColors.textMuted,
                    height: 1.5,
                  ),
                ),
              ],
              if (onAction != null && actionText != null) ...[
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    actionText!,
                    style: AppTypography.textSm.copyWith(
                      fontWeight: AppTypography.fontBold,
                    ),
                  ),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
