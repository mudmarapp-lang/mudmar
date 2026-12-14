import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/listing_entity.dart';
import 'package:Mudmar_app/features/favorites/presentation/controllers/favorites_controller.dart';
import '../../../../core/utils/snackbar_utils.dart';

class SearchListingCard extends ConsumerStatefulWidget {
  final ListingEntity listing;
  final VoidCallback onTap;

  const SearchListingCard({
    super.key,
    required this.listing,
    required this.onTap,
  });

  @override
  ConsumerState<SearchListingCard> createState() => _SearchListingCardState();
}

class _SearchListingCardState extends ConsumerState<SearchListingCard> {
  double? _distanceInMeters;

  @override
  void initState() {
    super.initState();
    _calculateDistance();
  }

  Future<void> _calculateDistance() async {
    if (widget.listing.location == null) return;
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        if (widget.listing.location!.lat == null ||
            widget.listing.location!.lng == null)
          return;
        final distance = const Distance().as(
          LengthUnit.Meter,
          LatLng(position.latitude, position.longitude),
          LatLng(widget.listing.location!.lat!, widget.listing.location!.lng!),
        );
        if (mounted) {
          setState(() {
            _distanceInMeters = distance;
          });
        }
      }
    } catch (e) {
      // Ignore if location is not available
    }
  }

  String _formatDistance() {
    if (_distanceInMeters == null) return tr('common.distanceUnknown');
    if (_distanceInMeters! < 1000) {
      return '${_distanceInMeters!.toInt()} ${tr('common.meters')}';
    } else {
      return '${(_distanceInMeters! / 1000).toStringAsFixed(1)} ${tr('common.km')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    String durationStr = tr('common.month');
    if (widget.listing.packages.isNotEmpty) {
      try {
        final cheapest = widget.listing.packages.reduce(
          (curr, next) => curr.price < next.price ? curr : next,
        );
        durationStr = tr('common.${cheapest.duration}');
      } catch (_) {}
    }

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        height: 330,
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            // Text Content (Start / Right side in RTL)
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      widget.listing.name,
                      style: AppTypography.textLg.copyWith(
                        fontWeight: AppTypography.fontBold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

                    // Rating Badge
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            widget.listing.averageRating.toStringAsFixed(1),
                            style: AppTypography.textXs.copyWith(
                              fontWeight: AppTypography.fontBold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${tr('reviews.excellent')} . ${widget.listing.totalReviews} ${tr('common.reviews')}',
                            style: AppTypography.textXs.copyWith(
                              color: AppColors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Location & Distance
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: AppColors.danger,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${tr('listings.district')} ${widget.listing.location?.district ?? ''} . ${tr('listings.distance')}: ${_formatDistance()}',
                            style: AppTypography.textXs.copyWith(
                              color: AppColors.textMuted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // CTA Button
                    if (widget.listing.packages.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tr('listings.viewAnnualSubscription'),
                          style: AppTypography.textXs.copyWith(
                            fontWeight: AppTypography.fontBold,
                            color: Colors.white,
                          ),
                        ),
                      ),

                    const SizedBox(height: 8),
                    // Amenities Text
                    Text(
                      widget.listing.amenities
                          .take(3)
                          .map((a) => tr('amenity.$a'))
                          .join(' . '),
                      style: AppTypography.textXs.copyWith(
                        fontWeight: AppTypography.fontMedium,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 8),
                    _buildFeatureItem(tr('listings.noUpfrontFees')),
                    _buildFeatureItem(tr('listings.cancelAnytime')),

                    const Spacer(),

                    // Price
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${widget.listing.startingPrice?.toInt() ?? 0} ${tr('common.currencySar')}',
                          style: AppTypography.textXl.copyWith(
                            fontWeight: AppTypography.fontBold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (widget.listing.discountPercentage != null &&
                            widget.listing.discountPercentage! > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${((widget.listing.startingPrice ?? 0) / (1 - widget.listing.discountPercentage! / 100)).toInt()} ${tr('common.currencySar')}',
                              style: AppTypography.textXs.copyWith(
                                color: AppColors.textMuted,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      '$durationStr . ${tr('listing.pricesIncludeTax')}',
                      style: AppTypography.textXs.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Image Content (End / Left side in RTL)
            Expanded(
              flex: 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: const Color(0xFF1E2024),
                    child: widget.listing.mainImageUrl != null
                        ? Image.network(
                            widget.listing.mainImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Center(
                                  child: Icon(
                                    Icons.image,
                                    color: AppColors.textMuted,
                                    size: 40,
                                  ),
                                ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.image,
                              color: AppColors.textMuted,
                              size: 40,
                            ),
                          ),
                  ),

                  // Diagonal stripes overlay (placeholder if no image, or stylistic choice)
                  if (widget.listing.mainImageUrl == null)
                    Positioned.fill(
                      child: CustomPaint(painter: StripesPainter()),
                    ),

                  // Badges
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Wrap(
                      direction: Axis.vertical,
                      spacing: 4,
                      children: [
                        if (widget.listing.totalReviews == 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.brand,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              tr('common.new'),
                              style: AppTypography.textXs.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        if (widget.listing.discountPercentage != null &&
                            widget.listing.discountPercentage! > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '-${widget.listing.discountPercentage}%',
                              style: AppTypography.textXs.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        if (widget.listing.isFeatured)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade400,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              tr('common.featured'),
                              style: AppTypography.textXs.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Favorite Icon
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Consumer(
                      builder: (context, ref, _) {
                        final isFavoriteAsync = ref.watch(
                          listingFavoriteStatusProvider(widget.listing.id),
                        );
                        final isFavorite = isFavoriteAsync.value ?? false;

                        return GestureDetector(
                          onTap: () async {
                            final controller = ref.read(
                              favoritesControllerProvider.notifier,
                            );
                            final error = await controller.toggleFavorite(
                              widget.listing.id,
                            );
                            if (error == null) {
                              ref.invalidate(
                                listingFavoriteStatusProvider(
                                  widget.listing.id,
                                ),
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
                            ),
                            child: Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: isFavorite
                                  ? AppColors.brand
                                  : Colors.white,
                              size: 16,
                            ),
                          ),
                        );
                      },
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

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.check, color: AppColors.success, size: 12),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: AppTypography.textXs.copyWith(color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class StripesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.02)
      ..strokeWidth = 2;

    for (double i = -size.height; i < size.width; i += 15) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
