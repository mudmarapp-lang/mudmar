import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../listings/domain/entities/listing_entity.dart';

class CompareMetricRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<ListingEntity> venues;
  final Widget Function(ListingEntity venue, bool isHighlighted) renderCell;
  final String? Function(String id)? badgeFor;
  final bool Function(String id)? highlightCell;
  final String? bestChoiceId;

  const CompareMetricRow({
    super.key,
    required this.label,
    required this.icon,
    required this.venues,
    required this.renderCell,
    this.badgeFor,
    this.highlightCell,
    this.bestChoiceId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Row Header (Aligned to End / RTL Right)
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.textSm.copyWith(
                  fontWeight: AppTypography.fontBold,
                  color: AppColors.textHeading,
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 18, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 12),

          // Values Row
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < venues.length; i++) ...[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(
                          0xFF14171A,
                        ), // Dark custom bg from screenshot
                        borderRadius: BorderRadius.circular(12),
                        gradient:
                            (badgeFor?.call(venues[i].id) != null ||
                                (highlightCell?.call(venues[i].id) ?? false))
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.brand.withValues(alpha: 0.2),
                                  AppColors.cardBg.withValues(alpha: 0.1),
                                ],
                              )
                            : const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFF25292D), Color(0xFF14171A)],
                              ),
                        border: Border.all(
                          color:
                              (badgeFor?.call(venues[i].id) != null ||
                                  (highlightCell?.call(venues[i].id) ?? false))
                              ? AppColors
                                    .brand // Green border for best/cheapest or highlight
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          renderCell(
                            venues[i],
                            badgeFor?.call(venues[i].id) != null,
                          ),
                          if (badgeFor?.call(venues[i].id) != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              badgeFor!.call(venues[i].id)!,
                              style: AppTypography.textXs.copyWith(
                                color: AppColors.brand,
                                fontWeight: AppTypography.fontBold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (i < venues.length - 1) const SizedBox(width: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
