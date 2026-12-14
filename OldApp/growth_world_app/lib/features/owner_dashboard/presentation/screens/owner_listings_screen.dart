import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:Mudmar_app/features/owner_dashboard/data/models/owner_dashboard_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../controllers/owner_dashboard_controller.dart';
import '../../data/repositories/owner_dashboard_repository.dart';
import '../controllers/add_listing_form_provider.dart';

class OwnerListingsScreen extends ConsumerStatefulWidget {
  const OwnerListingsScreen({super.key});

  @override
  ConsumerState<OwnerListingsScreen> createState() =>
      _OwnerListingsScreenState();
}

class _OwnerListingsScreenState extends ConsumerState<OwnerListingsScreen> {
  String _selectedStatus = 'all';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ownerDashboardControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('owner.myListings'), style: AppTypography.text2xl),
        backgroundColor: AppColors.pageBg,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Navigate to Add Listing Flow
          context.pushNamed('listing_editor_new');
        },
        backgroundColor: AppColors.brand,
        icon: const Icon(Icons.add, color: Colors.black),
        label: Text(
          tr('owner.addListing'),
          style: AppTypography.textBase.copyWith(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: state.when(
        data: (data) {
          final listings = data.listings;
          final filteredListings = _selectedStatus == 'all'
              ? listings
              : listings.where((l) => l.status == _selectedStatus).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildFilterChips(),
              const SizedBox(height: 16),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => ref
                      .read(ownerDashboardControllerProvider.notifier)
                      .refresh(),
                  child: filteredListings.isEmpty
                      ? _buildEmptyState()
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            bottom: 100,
                          ),
                          itemCount: filteredListings.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) =>
                              _buildListingCard(filteredListings[index]),
                        ),
                ),
              ),
            ],
          );
        },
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

  Widget _buildFilterChips() {
    final statuses = [
      {'key': 'all', 'label': tr('owner.statusAll')},
      {'key': 'active', 'label': tr('owner.statusActive')},
      {'key': 'pending', 'label': tr('owner.statusPending')},
      {'key': 'draft', 'label': tr('owner.statusDraft')},
      {'key': 'rejected', 'label': tr('owner.statusRejected')},
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: statuses.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final status = statuses[index];
          final isSelected = _selectedStatus == status['key'];
          return ChoiceChip(
            label: Text(status['label']!),
            selected: isSelected,
            onSelected: (selected) {
              if (selected) {
                setState(() => _selectedStatus = status['key']!);
              }
            },
            selectedColor: AppColors.brand,
            labelStyle: TextStyle(
              color: isSelected ? Colors.black : Colors.white,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
            backgroundColor: AppColors.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isSelected ? AppColors.brand : AppColors.cardBorder,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 100),
      children: [
        Icon(
          Icons.store_outlined,
          size: 64,
          color: AppColors.textMuted.withValues(alpha: 0.5),
        ),
        const SizedBox(height: 16),
        Text(
          tr('dashboard.myListingsEmptyTitle'),
          textAlign: TextAlign.center,
          style: AppTypography.textLg.copyWith(color: AppColors.textBody),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            tr('dashboard.myListingsEmptySub'),
            textAlign: TextAlign.center,
            style: AppTypography.textSm.copyWith(color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }

  String _getStatusTranslation(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return tr('owner.statusActive');
      case 'pending':
        return tr('owner.statusPending');
      case 'draft':
        return tr('owner.statusDraft');
      case 'rejected':
        return tr('owner.statusRejected');
      default:
        return status;
    }
  }

  Widget _buildListingCard(OwnerListingRowModel listing) {
    final lang = context.locale.languageCode;
    final name = listing.name[lang] ?? listing.name['en'] ?? 'Unknown';
    final statusColor = _getStatusColor(listing.status);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                ),
                child: listing.thumbnailUrl != null
                    ? Image.network(
                        listing.thumbnailUrl!.startsWith('http')
                            ? listing.thumbnailUrl!
                            : 'http://localhost:4000${listing.thumbnailUrl!}',
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => _buildPlaceholderImage(),
                      )
                    : _buildPlaceholderImage(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: AppTypography.textXl,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              _getStatusTranslation(
                                listing.status,
                              ).toUpperCase(),
                              style: AppTypography.textXs.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (listing.category != null)
                        Text(
                          listing.category!.name[lang] ??
                              listing.category!.name['en'] ??
                              '',
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      if (listing.status == 'rejected' &&
                          listing.rejectionReason != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            'Reason: ${listing.rejectionReason![lang] ?? listing.rejectionReason!['en']}',
                            style: AppTypography.textXs.copyWith(
                              color: Colors.redAccent,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 1, color: AppColors.cardBorder),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (listing.status == 'draft')
                  TextButton.icon(
                    onPressed: () {
                      context.pushNamed(
                        'listing_editor_images',
                        pathParameters: {'id': listing.id},
                      );
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: Text(tr('common.edit')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.brand,
                    ),
                  ),
                if (listing.status != 'draft')
                  TextButton.icon(
                    onPressed: _editingListingId == listing.id
                        ? null
                        : () => _editListing(context, listing.id),
                    icon: _editingListingId == listing.id
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.edit, size: 18),
                    label: Text(tr('common.edit')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.brand,
                    ),
                  ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _confirmDelete(context, listing.id),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(tr('common.delete')),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: 100,
      height: 100,
      color: Colors.grey[800],
      child: const Icon(Icons.store, size: 40, color: Colors.white54),
    );
  }

  String? _editingListingId;

  Future<void> _editListing(BuildContext context, String id) async {
    if (_editingListingId != null) return; // Prevent multiple clicks
    setState(() {
      _editingListingId = id;
    });

    try {
      final repo = ref.read(ownerDashboardRepositoryProvider);
      final data = await repo.getListingById(id);
      ref.read(addListingFormProvider.notifier).loadListing(data);
      if (context.mounted) {
        context.pushNamed('listing_editor_new');
      }
    } catch (e, stacktrace) {
      debugPrint('EDIT LISTING ERROR: $e');
      debugPrint('EDIT LISTING STACKTRACE: $stacktrace');
      if (context.mounted) {
        SnackbarUtils.showError(context, '${tr('common.error')}: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _editingListingId = null;
        });
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      case 'draft':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Future<void> _confirmDelete(BuildContext context, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: Text(tr('common.delete'), style: AppTypography.textXl),
        content: Text(
          tr('owner.deleteConfirmMsg'),
          style: AppTypography.textBase,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              tr('common.no'),
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr('common.yes'),
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(ownerDashboardRepositoryProvider).deleteListing(id);

        // Refresh explicitly instead of invalidate to show loading state smoothly
        ref.read(ownerDashboardControllerProvider.notifier).refresh();

        if (context.mounted) {
          SnackbarUtils.showSuccess(context, tr('owner.deleteSuccess'));
        }
      } catch (e) {
        if (context.mounted) {
          SnackbarUtils.showError(context, tr('owner.deleteError'));
        }
      }
    }
  }
}
