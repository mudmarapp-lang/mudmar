import '../../../../l10n/localization.dart';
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
      label: context.l10n.formattedValue8(
        (venue.name).toString(),
        (venue.priceLabel(context.l10n)).toString(),
        (venue.rating == null
                ? venue.ratingLabel(context.l10n)
                : context.l10n.outOfReviews(
                    venue.ratingLabel(context.l10n),
                    formatNumber(venue.reviewCount, context.l10n.localeName),
                  ))
            .toString(),
      ),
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
                  PositionedDirectional(
                    top: 0,
                    end: 0,
                    start: 0,
                    height: 164,
                    child: _photo(),
                  ),
                  PositionedDirectional(
                    top: 178,
                    start: 16,
                    end: 16,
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
                          venue.locationLabel(context.l10n),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          venue.rating == null
                              ? venue.ratingLabel(context.l10n)
                              : context.l10n.outOfReviews(
                                  (venue.ratingLabel(context.l10n)).toString(),
                                  (formatNumber(
                                    venue.reviewCount,
                                    context.l10n.localeName,
                                  )).toString(),
                                ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.brand,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          venue.priceLabel(context.l10n),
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
                  PositionedDirectional(
                    bottom: 59,
                    end: 16,
                    start: 16,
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
                          venue.locationLabel(context.l10n),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xC2FFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    end: 16,
                    start: 16,
                    bottom: 47,
                    child: Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: .15),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 9,
                    end: 16,
                    start: 16,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            venue.price == null
                                ? venue.priceLabel(context.l10n)
                                : context.l10n.from2(
                                    (venue.priceLabel(context.l10n)).toString(),
                                  ),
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
                    PositionedDirectional(
                      top: 14,
                      start: 12,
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
                                  venue.ratingLabel(context.l10n),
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
                PositionedDirectional(
                  top: 3,
                  end: 3,
                  child: IconButton(
                    tooltip: favorite
                        ? context.l10n.removeFromFavourites
                        : context.l10n.addToFavourites2,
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
