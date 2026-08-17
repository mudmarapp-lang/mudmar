import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:Mudmar_app/features/favorites/presentation/controllers/favorites_controller.dart';
import 'package:Mudmar_app/features/compare/presentation/controllers/compare_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/listing_entity.dart';
import '../../../../core/utils/snackbar_utils.dart';

class ListingCard extends ConsumerWidget {
  final ListingEntity listing;
  final VoidCallback onTap;

  const ListingCard({super.key, required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF14171A), // Very dark background like the image
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.brand.withOpacity(0.3), width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image Section
            Container(
              height: 200,
              color: Colors.black26,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (listing.mainImageUrl != null)
                    Image.network(
                      listing.mainImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                            child: Icon(
                              Icons.broken_image,
                              color: AppColors.textMuted,
                              size: 40,
                            ),
                          ),
                    )
                  else
                    const Center(
                      child: Icon(
                        Icons.business,
                        color: AppColors.textMuted,
                        size: 40,
                      ),
                    ),

                  // Top Overlay Row (Badges & Favorite)
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Badges (Top Left in RTL)
                        Row(
                          children: [
                            if (listing.totalReviews == 0) ...[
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
                              const SizedBox(width: 6),
                            ],
                            if (listing.discountPercentage != null &&
                                listing.discountPercentage! > 0) ...[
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
                              const SizedBox(width: 6),
                            ],
                            if (listing.isVerified) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2C2A1E),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  tr('common.verified'),
                                  style: AppTypography.textXs.copyWith(
                                    color: AppColors.brand,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            if (listing.isFeatured) ...[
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
                          ],
                        ),

                        // Icons (Top Right in RTL)
                        Row(
                          children: [
                            // Compare Icon
                            Consumer(
                              builder: (context, ref, _) {
                                final compareState = ref.watch(
                                  compareControllerProvider,
                                );
                                final isCompared = compareState.items.any(
                                  (item) => item.id == listing.id,
                                );

                                return GestureDetector(
                                  onTap: () {
                                    final controller = ref.read(
                                      compareControllerProvider.notifier,
                                    );
                                    if (isCompared) {
                                      controller.removeListing(listing.id);
                                      SnackbarUtils.showSuccess(
                                        context,
                                        tr(
                                          'listings.homeCompareRemove',
                                          namedArgs: {'name': listing.name},
                                        ),
                                      );
                                    } else {
                                      if (controller.hasSlots) {
                                        controller.addListing(listing);
                                        SnackbarUtils.showSuccess(
                                          context,
                                          tr(
                                            'listings.listingCardCompareAdded',
                                          ),
                                        );
                                      } else {
                                        SnackbarUtils.showError(
                                          context,
                                          tr(
                                            'listings.listingCardCompareLimit',
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isCompared
                                          ? AppColors.brand
                                          : Colors.black.withOpacity(0.5),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isCompared
                                            ? AppColors.brand
                                            : Colors.white30,
                                        width: 1,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.balance,
                                      color: isCompared
                                          ? Colors.black
                                          : Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            // Favorite Icon
                            Consumer(
                              builder: (context, ref, _) {
                                final isFavoriteAsync = ref.watch(
                                  listingFavoriteStatusProvider(listing.id),
                                );
                                final isFavorite =
                                    isFavoriteAsync.value ?? false;

                                return GestureDetector(
                                  onTap: () async {
                                    final controller = ref.read(
                                      favoritesControllerProvider.notifier,
                                    );
                                    final error = await controller
                                        .toggleFavorite(listing.id);
                                    if (error == null) {
                                      ref.invalidate(
                                        listingFavoriteStatusProvider(
                                          listing.id,
                                        ),
                                      );
                                      if (context.mounted) {
                                        SnackbarUtils.showSuccess(
                                          context,
                                          isFavorite
                                              ? tr(
                                                  'profile.removedFromFavorites',
                                                )
                                              : tr('profile.addedToFavorites'),
                                        );
                                      }
                                    } else if (context.mounted) {
                                      SnackbarUtils.showError(context, error);
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.5),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white30,
                                        width: 1,
                                      ),
                                    ),
                                    child: Icon(
                                      isFavorite
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: isFavorite
                                          ? AppColors.brand
                                          : Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Content Section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title and Rating Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Rating
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            color: AppColors.brand,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            listing.averageRating.toStringAsFixed(1),
                            style: AppTypography.textLg.copyWith(
                              fontWeight: AppTypography.fontBold,
                              color: AppColors.brand,
                            ),
                          ),
                        ],
                      ),

                      // Title
                      Expanded(
                        child: Text(
                          listing.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end, // RTL alignment
                          style: AppTypography.textXl.copyWith(
                            fontWeight: AppTypography.fontBold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Location
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        listing.location?.city ?? '',
                        style: AppTypography.textSm.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.textMuted,
                        size: 16,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Info Boxes
                  Row(
                    children: [
                      _buildInfoBox(
                        Icons.info_outline,
                        tr('listings.navPackages'),
                      ),
                      const SizedBox(width: 8),
                      _buildInfoBox(
                        Icons.directions_car_outlined,
                        tr('amenity.parking'),
                      ),
                      const SizedBox(width: 8),
                      _buildInfoBox(
                        Icons.access_time,
                        tr('listings.detailOpenHours'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  const Divider(color: Colors.white12, height: 1, thickness: 1),
                  const SizedBox(height: 16),

                  // Price Section
                  // Price Section
                  Builder(
                    builder: (context) {
                      double? displayPrice;
                      String titleKey =
                          'listings.listingCardPackageStarts'; // Generic fallback

                      // Try to find monthly price
                      if (listing.packages.isNotEmpty) {
                        try {
                          final monthlyPkg = listing.packages.firstWhere(
                            (p) => p.duration == 'month' && p.isActive,
                          );
                          displayPrice = monthlyPkg.price;
                          titleKey =
                              'listings.compareRowMonthlyPrice'; // "سعر الاشتراك الشهري"
                        } catch (_) {}
                      }

                      displayPrice ??= listing.startingPrice;

                      if (displayPrice == null) return const SizedBox.shrink();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            tr(titleKey),
                            textAlign: TextAlign.center,
                            style: AppTypography.textSm.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${displayPrice.toInt()} ${tr('common.currency_sar')}',
                            textAlign: TextAlign.center,
                            style: AppTypography.textXl.copyWith(
                              fontWeight: AppTypography.fontBold,
                              color: AppColors.brand,
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      );
                    },
                  ),

                  // Button
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.brand.withOpacity(0.5),
                        width: 2.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      tr('common.viewDetails'),
                      style: AppTypography.textLg.copyWith(
                        fontWeight: AppTypography.fontBold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBox(IconData icon, String text) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2024), // slightly lighter than card bg
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.textXs.copyWith(
                color: AppColors.textMuted,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
