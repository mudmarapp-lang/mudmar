import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:Mudmar_app/core/constants/api_endpoints.dart';
import 'package:Mudmar_app/features/owner_dashboard/data/models/owner_dashboard_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/di/locale_provider.dart';
import '../controllers/owner_dashboard_controller.dart';

class OwnerDashboardScreen extends ConsumerWidget {
  const OwnerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(localeProvider); // Rebuild on language change
    final state = ref.watch(ownerDashboardControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('owner.dashboard'), style: AppTypography.text2xl),
        backgroundColor: AppColors.pageBg,
        elevation: 0,
      ),
      body: state.when(
        data: (data) => RefreshIndicator(
          onRefresh: () =>
              ref.read(ownerDashboardControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Text(tr('owner.quickStats'), style: AppTypography.textXl),
              const SizedBox(height: 16),
              _buildStatsGrid(context, data.overview),
              const SizedBox(height: 32),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr('owner.myListings'), style: AppTypography.textXl),
                  TextButton(
                    onPressed: () => context.go('/owner/listings'),
                    child: Text(tr('owner.viewAll')),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildMyListings(context, data.listings),
              const SizedBox(height: 32),

              Text(tr('owner.pendingReviews'), style: AppTypography.textXl),
              const SizedBox(height: 16),
              _buildPendingReviews(context, data.overview.pendingReviews),
              const SizedBox(height: 100), // padding for bottom nav
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(tr('errors.general'), style: AppTypography.textLg),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref
                    .read(ownerDashboardControllerProvider.notifier)
                    .refresh(),
                child: Text(tr('common.retry')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, OwnerOverviewModel overview) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          title: tr('owner.activeListings'),
          value: overview.activeListings.toString(),
          icon: Icons.store,
          color: Colors.blue,
        ),
        _buildStatCard(
          title:
              'الاشتراكات المعلقة', // tr('owner.pendingSubscriptions') if exists, but we use arabic for now
          value: 'إدارة',
          icon: Icons.subscriptions,
          color: Colors.purple,
          onTap: () {
            context.pushNamed('owner_subscriptions');
          },
          action: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.brand.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  'تفعيل',
                  style: const TextStyle(
                    color: AppColors.brand,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.brand),
              ],
            ),
          ),
        ),
        _buildStatCard(
          title: tr('owner.avgRating'),
          value: overview.avgRating.toStringAsFixed(1),
          icon: Icons.star,
          color: Colors.amber,
        ),
        _buildStatCard(
          title: tr('owner.pendingReviews'),
          value: overview.pendingReviews.toString(),
          icon: Icons.rate_review,
          color: Colors.orange,
          onTap: () {
            context.pushNamed('owner_reviews');
          },
          action: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.brand.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  tr('common.all'),
                  style: const TextStyle(
                    color: AppColors.brand,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.brand),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
    Widget? action,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.textSm.copyWith(
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: AppTypography.text2xl.copyWith(
                    color: AppColors.textHeading,
                  ),
                ),
                if (action != null) action,
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyListings(
    BuildContext context,
    List<OwnerListingRowModel> listings,
  ) {
    if (listings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            tr('owner.noListings'),
            style: AppTypography.textBase.copyWith(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: listings.length > 5 ? 5 : listings.length,
        separatorBuilder: (context, index) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final listing = listings[index];
          final lang = context.locale.languageCode;
          final name = listing.name[lang] ?? listing.name['en'] ?? 'Unknown';

          final String? imageUrl = listing.thumbnailUrl;
          final String? absoluteImageUrl = imageUrl != null
              ? (imageUrl.startsWith('/')
                    ? '${ApiEndpoints.socketUrl}$imageUrl'
                    : imageUrl)
              : null;

          return InkWell(
            onTap: () {
              context.pushNamed(
                'listing_detail',
                pathParameters: {'slug': listing.slug},
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 300,
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadiusDirectional.horizontal(
                      start: Radius.circular(16),
                    ),
                    child: absoluteImageUrl != null
                        ? Image.network(
                            absoluteImageUrl,
                            width: 100,
                            height: 140,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Container(
                              width: 100,
                              color: Colors.grey[800],
                              child: const Icon(Icons.image_not_supported),
                            ),
                          )
                        : Container(
                            width: 100,
                            color: Colors.grey[800],
                            child: const Icon(
                              Icons.store,
                              size: 40,
                              color: Colors.white54,
                            ),
                          ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: AppTypography.textLg,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(
                                    listing.status,
                                  ).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  tr(
                                    'owner.status.${listing.status.toLowerCase()}',
                                  ).toUpperCase(),
                                  style: AppTypography.textXs.copyWith(
                                    color: _getStatusColor(listing.status),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.remove_red_eye,
                                      size: 10,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        tr('owner.previewListing'),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Colors.white70,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPendingReviews(BuildContext context, int count) {
    if (count == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            tr('owner.noPendingReviews'),
            style: AppTypography.textBase.copyWith(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.rate_review, color: Colors.orange, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count ${tr('owner.reviewsWaiting')}',
                  style: AppTypography.textLg,
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => context.pushNamed('owner_reviews'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
            ),
            child: Text(tr('owner.viewReviews')),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
