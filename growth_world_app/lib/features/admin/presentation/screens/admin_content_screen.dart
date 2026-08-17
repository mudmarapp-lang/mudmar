import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:Mudmar_app/features/listings/presentation/providers/featured_listings_provider.dart';
import 'package:Mudmar_app/features/listings/presentation/controllers/listings_controller.dart';
import 'package:Mudmar_app/features/admin/presentation/screens/admin_create_listing_screen.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/admin_providers.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';

class AdminContentScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;
  const AdminContentScreen({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends ConsumerState<AdminContentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(
          tr('admin.content'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amber,
          labelColor: Colors.amber,
          unselectedLabelColor: AppColors.textMuted,
          tabs: [
            Tab(text: tr('admin.listings')),
            Tab(text: tr('admin.reviews')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_ListingsTab(), _ReviewsTab()],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              backgroundColor: Colors.amber,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminCreateListingScreen(),
                  ),
                );
              },
              child: const Icon(Icons.add, color: Colors.black),
            )
          : null,
    );
  }
}

class _ListingsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(adminListingsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            onChanged: (val) {
              ref.read(adminListingsProvider.notifier).search(val);
            },
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: tr('common.search'),
              hintStyle: TextStyle(color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search, color: Colors.amber),
              filled: true,
              fillColor: AppColors.cardBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: listingsAsync.when(
            data: (data) {
              final list = data['listings'] as List;
              if (list.isEmpty) {
                return Center(
                  child: Text(
                    tr('common.noResults'),
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                );
              }
              return RefreshIndicator(
                color: Colors.amber,
                onRefresh: () async {
                  ref.invalidate(adminListingsProvider);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index == list.length) {
                      return const SizedBox(height: 100);
                    }
                    final item = AdminListingRow.fromJson(list[index]);
                    return _buildListingCard(context, ref, item);
                  },
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: Colors.amber),
            ),
            error: (e, st) => Center(
              child: Text(
                tr('common.error'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildListingCard(
    BuildContext context,
    WidgetRef ref,
    AdminListingRow item,
  ) {
    return Material(
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.white10),
      ),
      child: ListTile(
        title: Text(
          context.locale.languageCode == 'ar' ? item.nameAr : item.nameEn,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.ownerEmail,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                _buildChip(
                  item.status,
                  item.status == 'active'
                      ? Colors.green
                      : (item.status == 'pending' ? Colors.orange : Colors.red),
                ),
                if (item.isFeatured) const SizedBox(width: 8),
                if (item.isFeatured)
                  _buildChip(tr('admin.featured'), Colors.amber),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.more_vert, color: Colors.white54),
        onTap: () {
          _showListingActionSheet(context, ref, item);
        },
      ),
    );
  }

  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showListingActionSheet(
    BuildContext context,
    WidgetRef ref,
    AdminListingRow item,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Text(
                context.locale.languageCode == 'ar' ? item.nameAr : item.nameEn,
                style: AppTypography.textLg.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (item.status != 'active')
                ListTile(
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: Text(
                    tr('admin.approveListing'),
                    style: const TextStyle(color: Colors.green),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _updateListingStatus(ref, item.id, 'active');
                  },
                ),
              if (item.status != 'rejected')
                ListTile(
                  leading: const Icon(Icons.cancel, color: Colors.red),
                  title: Text(
                    tr('admin.rejectListing'),
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _updateListingStatus(ref, item.id, 'rejected');
                  },
                ),
              if (item.status == 'active')
                ListTile(
                  leading: const Icon(Icons.pause_circle, color: Colors.orange),
                  title: Text(
                    tr('admin.suspendListing'),
                    style: const TextStyle(color: Colors.orange),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _updateListingStatus(ref, item.id, 'suspended');
                  },
                ),
              ListTile(
                leading: Icon(
                  item.isFeatured ? Icons.star_border : Icons.star,
                  color: Colors.amber,
                ),
                title: Text(
                  item.isFeatured
                      ? tr('admin.removeFeatured')
                      : tr('admin.makeFeatured'),
                  style: const TextStyle(color: Colors.amber),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await _updateListingFeatured(ref, item.id, !item.isFeatured);
                },
              ),
              if (item.ownerEmail.isEmpty) ...[
                ListTile(
                  leading: const Icon(Icons.edit, color: Colors.blue),
                  title: Text(
                    tr('common.edit'),
                    style: const TextStyle(color: Colors.blue),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    context.pushNamed(
                      'admin_edit_listing',
                      pathParameters: {'id': item.id},
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.image, color: Colors.purple),
                  title: Text(
                    tr('owner.uploadImages'),
                    style: const TextStyle(color: Colors.purple),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    context.pushNamed(
                      'admin_manage_images',
                      pathParameters: {'id': item.id},
                    );
                  },
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateListingStatus(
    WidgetRef ref,
    String id,
    String status,
  ) async {
    try {
      await ref.read(adminRepositoryProvider).patchListing(id, {
        'status': status,
      });
      ref.invalidate(adminListingsProvider);
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _updateListingFeatured(
    WidgetRef ref,
    String id,
    bool isFeatured,
  ) async {
    try {
      await ref.read(adminRepositoryProvider).patchListing(id, {
        'isFeatured': isFeatured,
      });
      ref.invalidate(adminListingsProvider);
      ref.invalidate(featuredListingsProvider);
      ref.invalidate(listingsControllerProvider);
    } catch (e) {
      // Handle error
    }
  }
}

class _ReviewsTab extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ReviewsTab> createState() => _ReviewsTabState();
}

class _ReviewsTabState extends ConsumerState<_ReviewsTab> {
  String _selectedFilter =
      'pending'; // 'all', 'pending', 'approved', 'rejected', 'flagged'

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(adminReviewsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildFilterChip('pending', tr('admin.pendingReviews')),
              const SizedBox(width: 8),
              _buildFilterChip('approved', tr('common.approved')),
              const SizedBox(width: 8),
              _buildFilterChip('rejected', tr('common.rejected')),
              const SizedBox(width: 8),
              _buildFilterChip('flagged', tr('admin.flagged')),
              const SizedBox(width: 8),
              _buildFilterChip('all', tr('common.all')),
            ],
          ),
        ),
        Expanded(
          child: reviewsAsync.when(
            data: (data) {
              final list = data['reviews'] as List;
              if (list.isEmpty) {
                return Center(
                  child: Text(
                    tr('admin.noPendingActions'),
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                );
              }
              return RefreshIndicator(
                color: Colors.amber,
                onRefresh: () async {
                  ref.invalidate(adminReviewsProvider);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index == list.length) {
                      return const SizedBox(height: 100);
                    }
                    final item = AdminReviewRow.fromJson(list[index]);
                    return _buildReviewCard(context, item);
                  },
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: Colors.amber),
            ),
            error: (e, st) => Center(
              child: Text(
                tr('common.error'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: Colors.amber,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedFilter = value);
          if (value == 'flagged') {
            ref.read(adminReviewsProvider.notifier).setFilter(flagged: true);
          } else if (value == 'all') {
            ref
                .read(adminReviewsProvider.notifier)
                .setFilter(status: null, flagged: null);
          } else {
            ref
                .read(adminReviewsProvider.notifier)
                .setFilter(status: value, flagged: null);
          }
        }
      },
    );
  }

  Widget _buildReviewCard(BuildContext context, AdminReviewRow item) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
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
                  item.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              if (item.isFlagged)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Text(
                    tr('admin.flagged'),
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.locale.languageCode == 'ar'
                ? item.listingNameAr
                : item.listingNameEn,
            style: TextStyle(color: Colors.amber, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            '${tr('admin.by')}: ${item.userEmail}',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (item.status != 'rejected')
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _updateReviewStatus(item.id, 'rejected'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: Text(tr('common.reject')),
                  ),
                ),
              if (item.status != 'rejected' && item.status != 'approved')
                const SizedBox(width: 16),
              if (item.status != 'approved')
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _updateReviewStatus(item.id, 'approved'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(tr('common.approve')),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _updateReviewStatus(String id, String status) async {
    try {
      await ref.read(adminRepositoryProvider).patchReviewStatus(id, status);
      ref.invalidate(adminReviewsProvider);
    } catch (e) {
      // Ignore
    }
  }
}
