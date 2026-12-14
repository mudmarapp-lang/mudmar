import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../controllers/subscriptions_controller.dart';
import '../../domain/entities/subscription_entity.dart';

class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptionsState = ref.watch(subscriptionsControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          tr('profile.mySubscriptions'),
          style: AppTypography.text2xl.copyWith(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: subscriptionsState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (error, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                color: AppColors.danger,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                error.toString(),
                style: AppTypography.textBase.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref
                    .read(subscriptionsControllerProvider.notifier)
                    .fetchSubscriptions(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand,
                ),
                child: Text(
                  tr('common.retry'),
                  style: const TextStyle(color: Colors.black),
                ),
              ),
            ],
          ),
        ),
        data: (subscriptions) {
          if (subscriptions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.card_membership_outlined,
                    color: AppColors.textMuted.withOpacity(0.5),
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('common.noSubscriptions'), // Add to en.json/ar.json
                    style: AppTypography.textLg.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.brand,
            onRefresh: () => ref
                .read(subscriptionsControllerProvider.notifier)
                .fetchSubscriptions(),
            child: ListView.separated(
              padding: const EdgeInsets.only(
                top: 16,
                bottom: 96,
                left: 16,
                right: 16,
              ),
              itemCount: subscriptions.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final sub = subscriptions[index];
                return _SubscriptionCard(subscription: sub);
              },
            ),
          );
        },
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  final SubscriptionEntity subscription;

  const _SubscriptionCard({required this.subscription});

  @override
  Widget build(BuildContext context) {
    final isActive = subscription.status == 'active';
    final isExpired = subscription.status == 'expired';

    // Attempt to extract package name based on locale
    final locale = context.locale.languageCode;
    String pkgName = 'Unknown Package';
    if (subscription.packageSnapshot['name'] != null) {
      pkgName =
          subscription.packageSnapshot['name'][locale] ??
          subscription.packageSnapshot['name']['en'] ??
          pkgName;
    }

    String listingName = 'Unknown Venue';
    if (subscription.listingSnapshot['name'] != null) {
      listingName =
          subscription.listingSnapshot['name'][locale] ??
          subscription.listingSnapshot['name']['en'] ??
          listingName;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive
              ? AppColors.brand.withOpacity(0.5)
              : Colors.white.withOpacity(0.1),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  listingName,
                  style: AppTypography.textXl.copyWith(color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.brand.withOpacity(0.1)
                      : AppColors.textMuted.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive
                        ? AppColors.brand
                        : AppColors.textMuted.withOpacity(0.5),
                  ),
                ),
                child: Text(
                  tr(
                    'subscriptions.status_${subscription.status}',
                  ).toUpperCase(),
                  style: AppTypography.textXs.copyWith(
                    color: isActive ? AppColors.brand : AppColors.textMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            pkgName,
            style: AppTypography.textBase.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoColumn(
                tr('subscriptions.validFrom'),
                subscription.validFrom != null
                    ? DateFormat.yMMMd().format(subscription.validFrom!)
                    : tr('subscriptions.pendingValue'),
              ),
              _buildInfoColumn(
                tr('subscriptions.validUntil'),
                subscription.validUntil != null
                    ? DateFormat.yMMMd().format(subscription.validUntil!)
                    : tr('subscriptions.pendingValue'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('subscriptions.accessCode'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.textSm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  subscription.accessCode,
                  style: AppTypography.textXl.copyWith(
                    color: Colors.white,
                    letterSpacing: 2.0,
                  ),
                ),
              ],
            ),
          ),
          if (subscription.status == 'pending') ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.amber, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('subscriptions.pendingInstructions'),
                      style: AppTypography.textSm.copyWith(color: Colors.amber),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.textXs.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.textSm.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
