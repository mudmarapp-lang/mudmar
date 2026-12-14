import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/admin_providers.dart';
import '../../data/repositories/admin_repository.dart';
import '../controllers/admin_subscriptions_controller.dart';
import '../../../../core/router/app_router.dart';
import 'package:go_router/go_router.dart';

class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(adminOverviewProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(
          tr('admin.dashboard'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.payment, color: Colors.amber),
            onPressed: () {
              context.go('/admin/subscriptions');
            },
            tooltip: 'طلبات الاشتراك المعلقة',
          ),
        ],
      ),
      body: overviewAsync.when(
        data: (data) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminOverviewProvider);
          },
          color: Colors.amber,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatGrid(context, data),
                const SizedBox(height: 24),
                Text(
                  tr('admin.pendingActions'),
                  style: AppTypography.textXl.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildPendingListings(ref, data.pendingActionRows),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Colors.amber)),
        error: (e, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                tr('common.error'),
                style: const TextStyle(color: Colors.red),
              ),
              ElevatedButton(
                onPressed: () => ref.invalidate(adminOverviewProvider),
                child: Text(tr('common.retry')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatGrid(BuildContext context, data) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.4,
      children: [
        _buildStatCard(
          context: context,
          title: tr('admin.totalUsers'),
          value: data.totalUsers.toString(),
          icon: Icons.people,
          color: Colors.blue,
          route: '/admin/users',
        ),
        _buildStatCard(
          context: context,
          title: tr('admin.totalListings'),
          value: data.totalListings.toString(),
          icon: Icons.store,
          color: Colors.purple,
          route: '/admin/content',
        ),
        _buildStatCard(
          context: context,
          title: 'الاشتراكات المعلقة',
          value: data.pendingSubscriptions.toString(),
          icon: Icons.payment,
          color: Colors.orange,
          route: '/admin/subscriptions',
        ),
        _buildStatCard(
          context: context,
          title: tr('admin.pendingReviews'),
          value: data.pendingReviews.toString(),
          icon: Icons.rate_review,
          color: Colors.amber,
          route: '/admin/content?tab=reviews',
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String route,
  }) {
    return InkWell(
      onTap: () => context.go(route),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 28),
                  Text(
                    value,
                    style: AppTypography.text2xl.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTypography.textSm.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingListings(WidgetRef ref, List pendingRows) {
    if (pendingRows.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          tr('admin.noPendingActions'),
          style: AppTypography.textBase.copyWith(color: AppColors.textMuted),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pendingRows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = pendingRows[index];
        final isAr = context.locale.languageCode == 'ar';
        final title = isAr ? item.titleAr : item.titleEn;

        IconData iconData;
        Color iconColor;
        if (item.type == 'listing') {
          iconData = Icons.store;
          iconColor = Colors.purple;
        } else if (item.type == 'subscription') {
          iconData = Icons.payment;
          iconColor = Colors.orange;
        } else {
          iconData = Icons.rate_review;
          iconColor = Colors.amber;
        }

        return Material(
          color: AppColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.white10),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: iconColor.withOpacity(0.2),
              child: Icon(iconData, color: iconColor, size: 20),
            ),
            title: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              item.subtitle,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.green,
                  ),
                  onPressed: () async {
                    try {
                      if (item.type == 'listing') {
                        await ref.read(adminRepositoryProvider).patchListing(
                          item.id,
                          {'status': 'active'},
                        );
                      } else if (item.type == 'review') {
                        await ref
                            .read(adminRepositoryProvider)
                            .patchReviewStatus(item.id, 'approved');
                      } else if (item.type == 'subscription') {
                        await ref
                            .read(adminSubscriptionsControllerProvider.notifier)
                            .activateSubscription(item.id);
                      }
                      ref.invalidate(adminOverviewProvider);
                    } catch (_) {}
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                  onPressed: () async {
                    try {
                      if (item.type == 'listing') {
                        await ref.read(adminRepositoryProvider).patchListing(
                          item.id,
                          {'status': 'rejected'},
                        );
                      } else if (item.type == 'review') {
                        await ref
                            .read(adminRepositoryProvider)
                            .patchReviewStatus(item.id, 'rejected');
                      } else if (item.type == 'subscription') {
                        await ref
                            .read(adminSubscriptionsControllerProvider.notifier)
                            .rejectSubscription(item.id);
                      }
                      ref.invalidate(adminOverviewProvider);
                    } catch (_) {}
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
