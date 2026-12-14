import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:Mudmar_app/features/favorites/presentation/controllers/favorites_controller.dart';
import 'package:Mudmar_app/features/compare/presentation/controllers/compare_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/providers/app_settings_provider.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/di/auth_state_provider.dart';
import '../../domain/entities/listing_entity.dart';
import '../controllers/listing_detail_controller.dart';
import '../../../reviews/presentation/providers/reviews_provider.dart';
import '../../../reviews/presentation/widgets/review_card.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../reviews/presentation/widgets/owner_reply_sheet.dart';

class ListingDetailScreen extends ConsumerWidget {
  final String slugOrId;
  const ListingDetailScreen({super.key, required this.slugOrId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailState = ref.watch(listingDetailControllerProvider(slugOrId));

    return Scaffold(
      backgroundColor: AppColors.pageBg, // Dark background
      body: detailState.when(
        data: (listing) =>
            _ListingDetailContent(listing: listing, slugOrId: slugOrId),
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (error, _) => Center(child: Text('Error: $error')),
      ),
    );
  }
}

class _ListingDetailContent extends ConsumerWidget {
  final ListingEntity listing;
  final String slugOrId;
  const _ListingDetailContent({required this.listing, required this.slugOrId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(listingDetailControllerProvider(slugOrId));
            ref.invalidate(reviewsForListingProvider(listing.id));
          },
          color: AppColors.brand,
          backgroundColor: AppColors.cardBg,
          child: CustomScrollView(
            slivers: [
              _buildSliverAppBar(context),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(
                    bottom: 120.0,
                  ), // Padding for sticky footer
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitleSection(),
                      const SizedBox(height: 24),
                      _buildSummaryStrip(),
                      const SizedBox(height: 32),
                      _buildPlansAndPricing(),
                      const SizedBox(height: 32),
                      _buildServicesAndFacilities(),
                      const SizedBox(height: 32),
                      _buildContactSection(),
                      const SizedBox(height: 32),
                      _buildGallery(context),
                      const SizedBox(height: 32),
                      _buildBranches(context),
                      const SizedBox(height: 32),
                      _GuestReviewsSection(listing: listing),
                      const SizedBox(height: 32),
                      // _buildFooterInfo(),
                      const SizedBox(height: 32),
                      _buildAboutVenue(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Sticky Bottom Bar
        if (listing.startingPrice != null)
          Positioned.directional(
            textDirection: Directionality.of(context),
            start: 0,
            end: 0,
            bottom: 0,
            child: _buildStickyBottomBar(context, ref),
          ),
      ],
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 300.0,
      pinned: true,
      backgroundColor: AppColors.pageBg,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.4),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
            onPressed: () => context.pop(),
          ),
        ),
      ),
      actions: [
        Consumer(
          builder: (context, ref, _) {
            final compareState = ref.watch(compareControllerProvider);
            final isCompared = compareState.items.any(
              (item) => item.id == listing.id,
            );

            return Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 8.0,
                horizontal: 4.0,
              ),
              child: TextButton.icon(
                label: Text(
                  isCompared
                      ? tr('compare.removeFromCompare')
                      : tr('compare.addToCompare'),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: isCompared ? Colors.red : Colors.white,
                  backgroundColor: isCompared
                      ? Colors.red.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.2),
                ),
                icon: Icon(Icons.balance, size: 20),
                onPressed: () {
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
                        tr('listings.listingCardCompareAdded'),
                      );
                    } else {
                      SnackbarUtils.showError(
                        context,
                        tr('listings.listingCardCompareLimit'),
                      );
                    }
                  }
                },
              ),
            );
          },
        ),
        Consumer(
          builder: (context, ref, _) {
            final isFavoriteAsync = ref.watch(
              listingFavoriteStatusProvider(listing.id),
            );
            final isFavorite = isFavoriteAsync.value ?? false;

            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: isFavoriteAsync.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite ? AppColors.brand : Colors.white,
                          size: 20,
                        ),
                  onPressed: isFavoriteAsync.isLoading
                      ? null
                      : () async {
                          final isLoggedIn = ref.read(authStateProvider);
                          if (isLoggedIn.user == null) {
                            SnackbarUtils.showError(
                              context,
                              tr('auth.loginRequired'),
                              actionLabel: tr('auth.loginLink'),
                              onAction: () => context.pushNamed('login'),
                            );
                            return;
                          }
                          final errorMessage = await ref
                              .read(favoritesControllerProvider.notifier)
                              .toggleFavorite(listing.id);
                          if (context.mounted) {
                            if (errorMessage == null) {
                              ref.invalidate(
                                listingFavoriteStatusProvider(listing.id),
                              );
                              if (isFavorite) {
                                SnackbarUtils.showSuccess(
                                  context,
                                  tr('profile.removedFromFavorites'),
                                );
                              } else {
                                SnackbarUtils.showSuccess(
                                  context,
                                  tr('profile.addedToFavorites'),
                                );
                              }
                            } else {
                              SnackbarUtils.showError(context, errorMessage);
                            }
                          }
                        },
                ),
              ),
            );
          },
        ),
        // Padding(
        //   padding: const EdgeInsets.all(8.0),
        //   child: Container(
        //     decoration: BoxDecoration(
        //       color: Colors.black.withOpacity(0.4),
        //       shape: BoxShape.circle,
        //     ),
        //     child: IconButton(
        //       icon: const Icon(
        //         Icons.share_outlined,
        //         color: Colors.white,
        //         size: 20,
        //       ),
        //       onPressed: () {},
        //     ),
        //   ),
        // ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: _HeaderCarousel(listing: listing),
      ),
    );
  }

  Widget _buildTitleSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Logo
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: listing.logoUrl != null
                  ? Image.network(
                      listing.logoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _buildFallbackLogo(listing.name),
                    )
                  : _buildFallbackLogo(listing.name),
            ),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        listing.name,
                        style: AppTypography.text2xl.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 24,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (listing.isVerified) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brand.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.brand),
                        ),
                        child: Text(
                          tr('listing.verified'),
                          style: const TextStyle(
                            color: AppColors.brand,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                if (listing.totalReviews == 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      tr('common.noReviews'),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Text(
                        listing.averageRating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: AppColors.brand,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.star, color: AppColors.brand, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        tr(
                          'common.review_other',
                          namedArgs: {'count': listing.totalReviews.toString()},
                        ),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                if (listing.location != null)
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.textMuted,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${listing.location!.district}, ${listing.location!.city}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip() {
    String typeText = tr('listing.bothGenders');
    if (!listing.amenities.contains('women_section')) {
      typeText = tr('listing.maleOnly');
    }

    String durationStr = '';
    if (listing.packages.isNotEmpty) {
      try {
        final cheapest = listing.packages.reduce(
          (curr, next) => curr.price < next.price ? curr : next,
        );
        durationStr = ' / ${tr('common.${cheapest.duration}')}';
      } catch (_) {}
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.cardBg.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildSummaryItem(
              tr('listing.from'),
              '${listing.startingPrice?.toInt() ?? "-"}${tr('common.currencySar')}$durationStr',
              AppColors.brand,
            ),
            _buildSummaryItem(
              tr('listing.branches'),
              '1 ${tr('listing.branches')}',
              AppColors.brand,
            ),
            _buildSummaryItem(tr('listing.saveNow'), '—', AppColors.brand),
            _buildSummaryItem(tr('listing.type'), typeText, AppColors.brand),
            _buildSummaryItem(
              tr('listing.lastPriceUpdate'),
              tr('listing.twoDaysAgo'),
              AppColors.brand,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, String value, Color valueColor) {
    return Expanded(
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPlansAndPricing() {
    if (listing.packages.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  tr('listing.plansAndPricing'),
                  style: AppTypography.textXl.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('listing.pricesIncludeTax'),
                  style: const TextStyle(color: AppColors.brand, fontSize: 10),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: listing.packages.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final package = listing.packages[index];
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.brand.withOpacity(0.5),
                    width: 1.0,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      if (package.isPopular)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tr('listing.bestValue'),
                            style: const TextStyle(
                              color: AppColors.pageBg,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (package.isPopular) const SizedBox(height: 8),
                      Text(
                        package.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'listing.subscribeFor',
                          namedArgs: {
                            'price': package.price.toInt().toString(),
                            'currency': tr('common.currency_sar'),
                            'duration': tr('common.${package.duration}'),
                          },
                        ),
                        style: const TextStyle(
                          color: AppColors.brand,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr(
                          'listing.packageNote',
                          namedArgs: {
                            'duration': tr('common.${package.duration}'),
                          },
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildServicesAndFacilities() {
    if (listing.amenities.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr('listing.amenitiesTitle'),
                style: AppTypography.textXl.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              // Text(
              //   tr('listing.reportInaccuracy'),
              //   style: const TextStyle(color: AppColors.brand, fontSize: 10),
              // ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 80,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            scrollDirection: Axis.horizontal,
            itemCount: listing.amenities.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final amenity = listing.amenities[index];
              return Container(
                width: 90,
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _getAmenityIcon(amenity),
                      color: AppColors.brand,
                      size: 24,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatAmenityName(amenity),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContactSection() {
    if (listing.whatsappNumber == null && listing.branches.isEmpty)
      return const SizedBox.shrink();

    String? phone = listing.whatsappNumber;
    if (phone == null && listing.branches.isNotEmpty) {
      phone = listing.branches.first.phone ?? listing.branches.first.whatsapp;
    }

    if (phone == null || phone.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('listing.contactUs'),
            style: AppTypography.textXl.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final url = Uri.parse(
                      'https://wa.me/${phone?.replaceAll("+", "")}',
                    );
                    if (await canLaunchUrl(url)) {
                      await launchUrl(url);
                    }
                  },
                  icon: const Icon(Icons.chat, color: Colors.white),
                  label: Text(
                    'WhatsApp',
                    style: AppTypography.textBase.copyWith(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final url = Uri.parse('tel:$phone');
                    if (await canLaunchUrl(url)) {
                      await launchUrl(url);
                    }
                  },
                  icon: const Icon(Icons.call, color: Colors.white),
                  label: Text(
                    tr('listing.callNow'),
                    style: AppTypography.textBase.copyWith(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.cardBg,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: AppColors.brand),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getAmenityIcon(String amenity) {
    switch (amenity.toLowerCase()) {
      case 'wifi':
        return Icons.wifi;
      case 'parking':
        return Icons.local_parking;
      case 'locker':
        return Icons.lock_outline;
      case 'shower':
        return Icons.shower_outlined;
      case 'cafe':
        return Icons.local_cafe_outlined;
      case 'pool':
        return Icons.pool;
      case 'sauna':
        return Icons.hot_tub;
      case 'ac':
        return Icons.ac_unit;
      case 'elevator':
        return Icons.elevator_outlined;
      case 'prayer_room':
        return Icons.mosque_outlined;
      case 'women_section':
        return Icons.woman;
      case 'men_section':
        return Icons.man;
      case 'family_section':
        return Icons.family_restroom;
      case 'disabled_access':
        return Icons.accessible_forward;
      case 'towel_service':
        return Icons.dry_cleaning_outlined;
      case 'personal_trainer':
        return Icons.fitness_center;
      case 'nutrition_coaching':
        return Icons.restaurant_menu;
      case 'group_classes':
        return Icons.group_outlined;
      default:
        return Icons.check_circle_outline;
    }
  }

  String _formatAmenityName(String amenity) {
    String translated = tr('amenity.$amenity');
    if (translated == 'amenity.$amenity') {
      return amenity
          .split('_')
          .map(
            (word) => word.isNotEmpty
                ? '${word[0].toUpperCase()}${word.substring(1)}'
                : '',
          )
          .join(' ');
    }
    return translated;
  }

  Widget _buildGallery(BuildContext context) {
    if (listing.images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Text(
            tr('listing.photoGallery'),
            style: AppTypography.textXl.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 140,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            scrollDirection: Axis.horizontal,
            itemCount: listing.images.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final image = listing.images[index];
              return GestureDetector(
                onTap: () {
                  _showImageGallery(context, index);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    image.url,
                    width: 140,
                    height: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 140,
                      height: 140,
                      color: Colors.grey.shade900,
                      child: const Center(
                        child: Icon(
                          Icons.broken_image,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showImageGallery(BuildContext context, int initialIndex) {
    int currentIndex = initialIndex;
    final PageController pageController = PageController(
      initialPage: initialIndex,
    );

    showDialog(
      context: context,
      useSafeArea: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              backgroundColor: Colors.black.withOpacity(0.85),
              appBar: AppBar(title: Text(tr('common.gallery'))),
              body: Stack(
                children: [
                  PageView.builder(
                    itemCount: listing.images.length,
                    controller: pageController,
                    onPageChanged: (index) {
                      setState(() {
                        currentIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      return InteractiveViewer(
                        child: Image.network(
                          listing.images[index].url,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.white,
                                ),
                              ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 120,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.8),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.only(top: 24, bottom: 24),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        itemCount: listing.images.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final isSelected = index == currentIndex;
                          return GestureDetector(
                            onTap: () {
                              pageController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.brand
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  listing.images[index].url,
                                  fit: BoxFit.cover,
                                  opacity: AlwaysStoppedAnimation(
                                    isSelected ? 1.0 : 0.4,
                                  ),
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(color: Colors.grey.shade900),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBranches(BuildContext context) {
    final branches = listing.branches;
    final int branchCount = listing.totalBranchCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${tr('listing.branches')} ($branchCount)',
                style: AppTypography.textXl.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Icon(Icons.remove, color: AppColors.brand),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height:
              315, // Increased height to prevent text overflow for long addresses
          child: PageView.builder(
            controller: PageController(viewportFraction: 0.85),
            itemCount: branchCount,
            itemBuilder: (context, index) {
              // Index 0 is always the main location, index 1+ are additional branches
              final isMainBranch = index == 0;
              final branchName = isMainBranch
                  ? listing.name
                  : branches[index - 1].name;
              final branchAddress = isMainBranch
                  ? (listing.location != null
                        ? '${listing.location!.address}, ${listing.location!.city}'
                        : tr('listing.addressNotAvailable'))
                  : '${branches[index - 1].address}, ${branches[index - 1].city}';
              final googleMapsUrl = isMainBranch
                  ? null
                  : branches[index - 1].googleMapsUrl;

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child: listing.mainImageUrl != null
                          ? Image.network(
                              listing.mainImageUrl!,
                              height: 150,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    height: 150,
                                    color: Colors.grey.shade900,
                                    child: const Center(
                                      child: Icon(
                                        Icons.broken_image,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                            )
                          : Container(height: 150, color: Colors.grey.shade900),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            branchName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            branchAddress,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: TextButton.icon(
                              onPressed: () {
                                final branchLat = isMainBranch
                                    ? listing.location?.lat
                                    : branches[index - 1].lat;
                                final branchLng = isMainBranch
                                    ? listing.location?.lng
                                    : branches[index - 1].lng;
                                MapsLauncher.launchCoordinates(
                                  branchLat,
                                  branchLng,
                                  googleMapsUrl: googleMapsUrl,
                                );
                              },
                              icon: const Icon(
                                Icons.directions,
                                color: Colors.white,
                                size: 16,
                              ),
                              label: Text(
                                tr('listing.directions'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                backgroundColor: Colors.white.withOpacity(0.05),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Center(
            child: Column(
              children: [
                Text(
                  tr('listing.numberOfBranches'),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  branchCount.toString(),
                  style: const TextStyle(
                    color: AppColors.brand,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  tr('listing.branches'),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooterInfo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        children: [
          _buildInfoRow(Icons.info_outline, tr('listing.importantInfo')),
          const SizedBox(height: 8),
          _buildInfoRow(Icons.card_giftcard, tr('listing.limitedTimeOffers')),
          const SizedBox(height: 8),
          _buildInfoRow(
            Icons.price_change_outlined,
            tr('listing.pricesMayVary'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildAboutVenue() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('listing.aboutVenue'),
              style: AppTypography.textXl.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              listing.shortDescription,
              textAlign: TextAlign.justify,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              tr('listing.overview'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              listing.description,
              textAlign: TextAlign.justify,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickyBottomBar(BuildContext context, WidgetRef ref) {
    String durationStr = tr('common.month');
    if (listing.packages.isNotEmpty) {
      try {
        final cheapest = listing.packages.reduce(
          (curr, next) => curr.price < next.price ? curr : next,
        );
        durationStr = tr('common.${cheapest.duration}');
      } catch (_) {}
    }

    final settingsAsync = ref.watch(appSettingsProvider);
    final isPaymentsEnabled =
        settingsAsync.valueOrNull?.paymentsEnabled ?? true;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          decoration: BoxDecoration(
            color: AppColors.pageBg.withOpacity(0.9),
            border: const Border(top: BorderSide(color: AppColors.cardBorder)),
          ),
          child: Row(
            children: [
              // Location Button
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: IconButton(
                  icon: const Icon(Icons.location_on, color: Colors.white),
                  onPressed: () {
                    MapsLauncher.launchCoordinates(
                      listing.location?.lat,
                      listing.location?.lng,
                      googleMapsUrl: listing.location?.googleMapsUrl,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              // Subscribe Button
              Expanded(
                child: ElevatedButton(
                  onPressed: isPaymentsEnabled
                      ? () {
                          final isLoggedIn = ref.read(authStateProvider);
                          if (isLoggedIn.user == null) {
                            SnackbarUtils.showError(
                              context,
                              tr('auth.loginRequired'),
                              actionLabel: tr('auth.loginLink'),
                              onAction: () => context.pushNamed('login'),
                            );
                            return;
                          }
                          context.pushNamed(
                            'venue_checkout',
                            pathParameters: {
                              'slug': listing.slug ?? listing.id,
                            },
                            extra: listing,
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPaymentsEnabled
                        ? AppColors.brand
                        : Colors.grey.shade800,
                    foregroundColor: isPaymentsEnabled
                        ? AppColors.pageBg
                        : Colors.grey.shade400,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                    disabledBackgroundColor: Colors.grey.shade800,
                    disabledForegroundColor: Colors.grey.shade400,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      spacing: 8,
                      children: [
                        const Icon(Icons.credit_card, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isPaymentsEnabled
                                ? tr(
                                    'listing.subscribeFor',
                                    namedArgs: {
                                      'price':
                                          listing.startingPrice
                                              ?.toInt()
                                              .toString() ??
                                          "-",
                                      'currency': tr('common.currency_sar'),
                                      'duration': durationStr,
                                    },
                                  )
                                : 'التسجيل من التطبيق غير متاح حالياً', // View-only text
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isPaymentsEnabled) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_ios, size: 16),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackLogo(String name) {
    return Container(
      color: AppColors.brand.withOpacity(0.2),
      child: Center(
        child: Text(
          name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'M',
          style: AppTypography.text2xl.copyWith(
            color: AppColors.brand,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _HeaderCarousel extends StatefulWidget {
  final ListingEntity listing;
  const _HeaderCarousel({required this.listing});

  @override
  State<_HeaderCarousel> createState() => _HeaderCarouselState();
}

class _HeaderCarouselState extends State<_HeaderCarousel> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    final int itemCount = widget.listing.images.isNotEmpty
        ? widget.listing.images.length
        : (widget.listing.mainImageUrl != null ? 1 : 0);
    if (itemCount <= 1) return;

    if (_currentIndex < itemCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _pageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    final int itemCount = widget.listing.images.isNotEmpty
        ? widget.listing.images.length
        : (widget.listing.mainImageUrl != null ? 1 : 0);
    if (itemCount <= 1) return;

    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _pageController.animateToPage(
        itemCount - 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    List<String> displayImages = [];
    if (widget.listing.images.isNotEmpty) {
      displayImages = widget.listing.images.map((img) => img.url).toList();
    } else if (widget.listing.mainImageUrl != null) {
      displayImages = [widget.listing.mainImageUrl!];
    }

    if (displayImages.isEmpty) {
      return Container(color: AppColors.cardBg);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          scrollBehavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
            },
          ),
          controller: _pageController,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          itemCount: displayImages.length,
          itemBuilder: (context, index) {
            return Image.network(
              displayImages[index],
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, error, stackTrace) => Container(
                color: AppColors.pageBg,
                child: const Center(
                  child: Icon(
                    Icons.broken_image,
                    color: AppColors.textMuted,
                    size: 40,
                  ),
                ),
              ),
            );
          },
        ),

        // Bottom fade gradient
        Positioned.directional(
          textDirection: Directionality.of(context),
          bottom: 0,
          start: 0,
          end: 0,
          height: 150,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppColors.pageBg.withOpacity(0.8),
                  AppColors.pageBg,
                ],
              ),
            ),
          ),
        ),

        // Previous arrow button
        if (displayImages.length > 1)
          Positioned.directional(
            textDirection: Directionality.of(context),
            start: 16,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: _previousPage,
                ),
              ),
            ),
          ),

        // Next arrow button
        if (displayImages.length > 1)
          Positioned.directional(
            textDirection: Directionality.of(context),
            end: 16,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: _nextPage,
                ),
              ),
            ),
          ),

        // Carousel Indicators
        if (displayImages.length > 1)
          Positioned.directional(
            textDirection: Directionality.of(context),
            bottom: 30, // Just above the title section
            start: 0,
            end: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(displayImages.length, (index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentIndex == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentIndex == index
                        ? AppColors.brand
                        : Colors.white.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _GuestReviewsSection extends ConsumerWidget {
  final ListingEntity listing;

  const _GuestReviewsSection({required this.listing});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsState = ref.watch(reviewsForListingProvider(listing.id));
    final authState = ref.watch(authStateProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr('listing.guestReviews'),
                style: AppTypography.textXl.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (authState.isAuthenticated)
                TextButton(
                  onPressed: () {
                    context.pushNamed(
                      'write_review',
                      pathParameters: {'listingId': listing.id},
                      extra: {'name': listing.name, 'slug': listing.slug},
                    );
                  },
                  child: Text(
                    tr('review.writeReview'),
                    style: const TextStyle(
                      color: AppColors.brand,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (listing.totalReviews == 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tr('common.noReviews'),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('listing.rating'),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    listing.averageRating.toStringAsFixed(1),
                    style: const TextStyle(
                      color: AppColors.brand,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                    ),
                  ),
                  Row(
                    children: List.generate(
                      5,
                      (index) => Icon(
                        index < listing.averageRating.floor()
                            ? Icons.star
                            : Icons.star_border,
                        color: AppColors.brand,
                        size: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    listing.totalReviews == 1
                        ? tr('common.review_one', namedArgs: {'count': '1'})
                        : tr(
                            'common.review_other',
                            namedArgs: {
                              'count': listing.totalReviews.toString(),
                            },
                          ),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Detailed breakdown bars
                  _buildReviewBar(
                    '5',
                    listing.ratingBreakdown['5'] ?? 0,
                    listing.totalReviews,
                  ),
                  _buildReviewBar(
                    '4',
                    listing.ratingBreakdown['4'] ?? 0,
                    listing.totalReviews,
                  ),
                  _buildReviewBar(
                    '3',
                    listing.ratingBreakdown['3'] ?? 0,
                    listing.totalReviews,
                  ),
                  _buildReviewBar(
                    '2',
                    listing.ratingBreakdown['2'] ?? 0,
                    listing.totalReviews,
                  ),
                  _buildReviewBar(
                    '1',
                    listing.ratingBreakdown['1'] ?? 0,
                    listing.totalReviews,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          reviewsState.when(
            data: (reviews) {
              if (reviews.isEmpty) {
                if (listing.totalReviews == 0) return const SizedBox.shrink();
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      tr('common.noTextReviews'),
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                );
              }
              return Column(
                children: reviews.map((r) {
                  final isOwner =
                      authState.isAuthenticated &&
                      authState.user?.id == listing.ownerId;
                  return ReviewCard(
                    review: r,
                    isOwnerView: isOwner,
                    onReply: isOwner
                        ? () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: AppColors.cardBg,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(20),
                                ),
                              ),
                              builder: (_) => OwnerReplySheet(reviewId: r.id),
                            );
                          }
                        : null,
                  );
                }).toList(),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            ),
            error: (err, st) => const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewBar(String starLabel, int count, int total) {
    final double ratio = total > 0 ? (count / total) : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Row(
              children: [
                Text(
                  starLabel,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.star, color: AppColors.brand, size: 10),
              ],
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: Colors.white10,
                color: AppColors.brand,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 30,
            child: Text(
              count.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
