import 'package:easy_localization/easy_localization.dart' show tr;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/listing_entity.dart';
import '../../../favorites/presentation/controllers/favorites_controller.dart';
import '../../../../core/utils/snackbar_utils.dart';

class HomeListingCard extends ConsumerWidget {
  final ListingEntity listing;
  final VoidCallback onTap;
  final double width;

  const HomeListingCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.width = 240,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String durationStr = tr('common.perMonth');
    if (listing.packages.isNotEmpty) {
      try {
        final cheapest = listing.packages.reduce(
          (curr, next) => curr.price < next.price ? curr : next,
        );
        durationStr = '/ ${tr('common.${cheapest.duration}')}';
      } catch (_) {}
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: const Color(0xFF14171A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Background Image
            if (listing.mainImageUrl != null)
              Positioned.fill(
                child: Image.network(
                  listing.mainImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(
                      Icons.business,
                      color: Colors.white10,
                      size: 40,
                    ),
                  ),
                ),
              )
            else
              const Positioned.fill(
                child: Center(
                  child: Icon(Icons.business, color: Colors.white10, size: 40),
                ),
              ),

            // Gradient Overlay
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.cardBg,
                      AppColors.cardBg,
                      AppColors.cardBg.withOpacity(0.2),

                      Colors.transparent, // Transparent at top
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    stops: const [0.0, 0.35, 0.5, 0.8],
                  ),
                ),
              ),
            ),

            // Top Badges (New & Favorite)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (listing.totalReviews == 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tr('common.new'),
                            style: AppTypography.textXs.copyWith(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (listing.discountPercentage != null &&
                          listing.discountPercentage! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '-${listing.discountPercentage}%',
                            style: AppTypography.textXs.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (listing.isFeatured)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade400,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tr('common.featured'),
                            style: AppTypography.textXs.copyWith(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),

                  // Favorite Icon
                  Consumer(
                    builder: (context, ref, _) {
                      final isFavoriteAsync = ref.watch(
                        listingFavoriteStatusProvider(listing.id),
                      );
                      final isFavorite = isFavoriteAsync.value ?? false;

                      return GestureDetector(
                        onTap: () async {
                          final controller = ref.read(
                            favoritesControllerProvider.notifier,
                          );
                          final error = await controller.toggleFavorite(
                            listing.id,
                          );
                          if (error == null) {
                            ref.invalidate(
                              listingFavoriteStatusProvider(listing.id),
                            );
                            if (context.mounted) {
                              SnackbarUtils.showSuccess(
                                context,
                                isFavorite
                                    ? tr('profile.removedFromFavorites')
                                    : tr('profile.addedToFavorites'),
                              );
                            }
                          } else if (context.mounted) {
                            SnackbarUtils.showError(context, error);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white30, width: 1),
                          ),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? AppColors.brand : Colors.white,
                            size: 16,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Bottom Content
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    listing.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                    style: AppTypography.textLg.copyWith(
                      fontWeight: AppTypography.fontBold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (listing.location != null)
                    Text(
                      '${listing.location!.district}، ${listing.location!.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                      style: AppTypography.textXs.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (listing.startingPrice != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Text(
                          tr('common.startsFrom'),
                          style: AppTypography.textXs.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          '${listing.startingPrice!.toInt()} ${tr('common.currency_sar')} ',
                          style: AppTypography.textSm.copyWith(
                            fontWeight: AppTypography.fontBold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          durationStr,
                          style: AppTypography.textXs.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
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
