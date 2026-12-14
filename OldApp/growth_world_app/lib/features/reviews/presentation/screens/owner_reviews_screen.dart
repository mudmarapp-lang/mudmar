import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/reviews_provider.dart';
import '../widgets/review_card.dart';
import '../widgets/owner_reply_sheet.dart';
import '../widgets/flag_review_dialog.dart';

class OwnerReviewsScreen extends ConsumerStatefulWidget {
  const OwnerReviewsScreen({super.key});

  @override
  ConsumerState<OwnerReviewsScreen> createState() => _OwnerReviewsScreenState();
}

class _OwnerReviewsScreenState extends ConsumerState<OwnerReviewsScreen> {
  String _filter = 'all'; // all, unreplied, flagged

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ownerReviewsProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('owner.reviews'), style: AppTypography.text2xl),
        backgroundColor: AppColors.pageBg,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('all', tr('common.all')),
                  const SizedBox(width: 8),
                  _buildFilterChip('unreplied', tr('owner.unreplied')),
                  const SizedBox(width: 8),
                  _buildFilterChip('flagged', tr('owner.flagged')),
                ],
              ),
            ),
          ),
          Expanded(
            child: state.when(
              data: (reviews) {
                final filtered = reviews.where((r) {
                  if (_filter == 'unreplied') return r.ownerReply == null;
                  if (_filter == 'flagged') return r.isFlagged;
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No reviews found', style: TextStyle(color: AppColors.textMuted)),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.refresh(ownerReviewsProvider.future),
                  color: AppColors.brand,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final review = filtered[index];
                      return ReviewCard(
                        review: review,
                        isOwnerView: true,
                        onReply: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: AppColors.pageBg,
                            builder: (_) => OwnerReplySheet(reviewId: review.id),
                          );
                        },
                        onFlag: () {
                          showDialog(
                            context: context,
                            builder: (_) => FlagReviewDialog(reviewId: review.id),
                          );
                        },
                      );
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.brand)),
              error: (err, st) => Center(child: Text(tr('common.error'), style: const TextStyle(color: AppColors.danger))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _filter = value),
      backgroundColor: Colors.transparent,
      selectedColor: AppColors.brand.withOpacity(0.2),
      checkmarkColor: AppColors.brand,
      side: BorderSide(
        color: isSelected ? AppColors.brand : Colors.white24,
      ),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.brand : Colors.white,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
