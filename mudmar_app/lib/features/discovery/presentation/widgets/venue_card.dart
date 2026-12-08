import '../../../favorites/favorite_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../core/design/design_asset.dart';
import '../../domain/venue.dart';

class VenueCard extends ConsumerWidget {
  const VenueCard(
    this.venue, {
    super.key,
    this.compact = false,
    this.nearby = false,
  });
  final Venue venue;
  final bool compact, nearby;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(favoriteProvider(venue.id)).value ?? false;
    final height = nearby
        ? 320.0
        : compact
        ? 292.0
        : 244.0;
    return Semantics(
      label:
          '${venue.name}، ${venue.priceLabel}، ${venue.rating == null ? venue.ratingLabel : '${venue.ratingLabel} من ٥، ${arabicNumber(venue.reviewCount)} تقييم'}',
      child: Material(
        color: nearby ? Colors.white : AppColors.ink,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/places/${venue.id}'),
          child: SizedBox(
            width: compact ? 260 : double.infinity,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (nearby) ...[
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 164,
                    child: _photo(),
                  ),
                  Positioned(
                    top: 178,
                    right: 16,
                    left: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          venue.name,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          venue.location,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          venue.rating == null
                              ? venue.ratingLabel
                              : '${venue.ratingLabel} من ٥ · ${arabicNumber(venue.reviewCount)} تقييم',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.brand,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          venue.priceLabel,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          venue.amenities.take(3).join(' · '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  _photo(),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x0A060D0B),
                          Color(0x1F060D0B),
                          Color(0xCC060D0B),
                          Color(0xFA060D0B),
                        ],
                        stops: [0, .35, .68, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 59,
                    left: 16,
                    right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          venue.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 17 : 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          venue.location,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xC2FFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 47,
                    child: Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: .15),
                    ),
                  ),
                  Positioned(
                    bottom: 9,
                    left: 16,
                    right: 16,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            venue.price == null
                                ? venue.priceLabel
                                : 'يبدأ من ${venue.priceLabel}',
                            style: TextStyle(
                              fontSize: compact ? 14 : 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .14),
                          ),
                          child: const Center(
                            child: DesignAsset(
                              '25_1327_imgIconDiscoverChevron',
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (venue.rating != null)
                    Positioned(
                      top: 14,
                      right: 12,
                      child: Container(
                        width: 72,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xB8050D0A),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .18),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            const DesignAsset(
                              '25_1327_imgIconDiscoverStar',
                              size: 14,
                            ),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  venue.ratingLabel,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
                Positioned(
                  top: 3,
                  left: 3,
                  child: IconButton(
                    tooltip: favorite
                        ? 'إزالة من المفضلة'
                        : 'إضافة إلى المفضلة',
                    onPressed: () {
                      togglePlaceFavorite(context, ref, venue.id);
                    },
                    icon: Container(
                      width: nearby ? 38 : 32,
                      height: nearby ? 38 : 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: nearby ? Colors.white : const Color(0xAD050D0A),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .22),
                        ),
                      ),
                      child: Center(
                        child: favorite
                            ? Icon(
                                Icons.favorite,
                                size: 20,
                                color: nearby
                                    ? AppColors.brand
                                    : AppColors.lime,
                              )
                            : DesignAsset(
                                nearby
                                    ? '7_837_imgIconHeart'
                                    : '25_1327_imgIconDiscoverHeart',
                                size: nearby ? 24 : 18,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _photo() {
    final fallback = Container(
      color: AppColors.soft,
      child: const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          size: 32,
          color: AppColors.muted,
        ),
      ),
    );
    if (venue.image.isEmpty) return fallback;
    if (venue.image.startsWith('assets/')) {
      return Image.asset(venue.image, fit: BoxFit.cover);
    }
    return Image.network(
      venue.image,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => fallback,
    );
  }
}
