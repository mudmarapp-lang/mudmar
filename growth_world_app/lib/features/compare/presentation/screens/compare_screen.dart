import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../listings/presentation/controllers/listings_controller.dart';
import '../../../listings/presentation/widgets/listing_card.dart';
import '../../../listings/domain/entities/listing_entity.dart';
import '../../utils/compare_highlights.dart';
import '../controllers/compare_controller.dart';
import '../widgets/compare_metric_row.dart';
import '../../../../core/widgets/empty_state_widget.dart';

class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Force rebuild when locale changes
    context.locale;

    final compareState = ref.watch(compareControllerProvider);
    final isReady = ref.read(compareControllerProvider.notifier).isReady;

    final isRtl = context.locale.languageCode == 'ar';

    return Directionality(
      textDirection: isRtl ? ui.TextDirection.rtl : ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.black, // Dark background
        appBar: AppBar(
          title: Text(tr('nav.compare')),
          actions: [
            if (compareState.items.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.share_outlined),
                onPressed: () {
                  // Share functionality
                },
              ),
          ],
        ),
        body: RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: AppColors.cardBg,
          onRefresh: () async {
            ref.invalidate(listingsControllerProvider);
            await Future.delayed(const Duration(milliseconds: 100));
          },
          child: isReady
              ? _buildCompareGrid(context, ref, compareState)
              : _buildEmptyState(context, ref, compareState),
        ),
        floatingActionButton: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (child, animation) {
            return SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 1.2),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: FadeTransition(opacity: animation, child: child),
            );
          },
          child: compareState.items.length >= 2
              ? const _BottomActionButons(key: ValueKey('action_buttons'))
              : const SizedBox.shrink(key: ValueKey('empty_buttons')),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    WidgetRef ref,
    CompareState state,
  ) {
    final listingsState = ref.watch(listingsControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          if (state.items.length == 1) ...[
            Center(
              child: SizedBox(
                width: 280,
                child: ListingCard(
                  listing: state.items.first,
                  onTap: () => context.pushNamed(
                    'listing_detail',
                    pathParameters: {
                      'slug': state.items.first.slug ?? state.items.first.id,
                    },
                  ),
                ),
              ),
            ),
          ] else ...[
            EmptyStateWidget(
              icon: Icons.compare_arrows_rounded,
              title: tr('listings.compareNeedMoreTitle'),
              subtitle: tr('listings.compareNeedMoreDesc'),
            ),
          ],
          const SizedBox(height: 40),
          if (state.items.length < compareMaxItems) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('listings.compareAddClub'),
                  style: AppTypography.textLg.copyWith(
                    fontWeight: AppTypography.fontSemiBold,
                  ),
                ),
                Text(
                  '${tr('listings.compareCounter', namedArgs: {'count': state.items.length.toString()})} / $compareMaxItems',
                  style: AppTypography.textSm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            listingsState.when(
              data: (listings) {
                final unselected = listings
                    .where((l) => !state.items.any((i) => i.id == l.id))
                    .take(5)
                    .toList();
                return SizedBox(
                  height: 690,
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 85, top: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: unselected.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 16),
                    itemBuilder: (context, index) {
                      final listing = unselected[index];
                      return SizedBox(
                        width: 280,
                        child: ListingCard(
                          listing: listing,
                          onTap: () => context.pushNamed(
                            'listing_detail',
                            pathParameters: {
                              'slug': listing.slug ?? listing.id,
                            },
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompareGrid(
    BuildContext context,
    WidgetRef ref,
    CompareState state,
  ) {
    final highlights = computeCompareHighlights(state.items);
    final bestChoiceId = pickBestChoiceId(state.items);
    final bestChoice = state.items.firstWhere(
      (element) => element.id == bestChoiceId,
      orElse: () => state.items.first,
    );

    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Cards Grid
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < state.items.length; i++) ...[
                            Expanded(
                              child: _buildTopClubCard(
                                context,
                                ref,
                                state.items[i],
                                state.items[i].id == bestChoiceId,
                              ),
                            ),
                            if (i < state.items.length - 1)
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                    ),

                    // Golden Banner
                    _buildGoldenBanner(context, bestChoice),

                    // Comparison Details Header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            tr('listings.compareDetails'),
                            style: AppTypography.textSm.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: AppTypography.fontMedium,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Metrics
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          CompareMetricRow(
                            label: tr('listings.compareRowMonthlyPrice'),
                            icon: Icons.local_offer_outlined,
                            venues: state.items,
                            bestChoiceId: bestChoiceId,
                            badgeFor: (id) =>
                                highlights[id]?.contains(
                                      CompareHighlightKey.cheapest,
                                    ) ==
                                    true
                                ? tr('listings.compareBadgeCheapest')
                                : null,
                            renderCell: (v, isHighlighted) {
                              final monthlyPrice = getMonthlyPrice(v);
                              return Text(
                                monthlyPrice != null && monthlyPrice > 0
                                    ? '${monthlyPrice.toInt()} ${tr('common.currency_sar')}'
                                    : tr('listings.compareNotAvailable'),
                                style: AppTypography.textBase.copyWith(
                                  color: Colors.white,
                                  fontWeight: AppTypography.fontBold,
                                ),
                                textAlign: TextAlign.center,
                              );
                            },
                          ),
                          CompareMetricRow(
                            label: tr('listings.compareRowBranches'),
                            icon: Icons.business_outlined,
                            venues: state.items,
                            bestChoiceId: bestChoiceId,
                            badgeFor: (id) =>
                                highlights[id]?.contains(
                                      CompareHighlightKey.mostBranches,
                                    ) ==
                                    true
                                ? tr('listings.compareBadgeMostBranches')
                                : null,
                            renderCell: (v, isHighlighted) => Text(
                              tr(
                                'listings.compareBranchCount',
                                namedArgs: {
                                  'count': v.totalBranchCount.toString(),
                                },
                              ),
                              style: AppTypography.textBase.copyWith(
                                color: Colors.white,
                                fontWeight: AppTypography.fontBold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          CompareMetricRow(
                            label: tr('listings.compareRow24h'),
                            icon: Icons.schedule_outlined,
                            venues: state.items,
                            bestChoiceId: bestChoiceId,
                            highlightCell: (id) => state.items.firstWhere((e) => e.id == id).is24Hours,
                            renderCell: (v, isHighlighted) =>
                                _BoolCell(value: v.is24Hours),
                          ),
                          CompareMetricRow(
                            label: tr('listings.compareRowPool'),
                            icon: Icons.pool_outlined,
                            venues: state.items,
                            bestChoiceId: bestChoiceId,
                            highlightCell: (id) => state.items.firstWhere((e) => e.id == id).amenities.any(
                                (a) => a.toLowerCase().contains('pool') || a.toLowerCase().contains('مسبح')
                            ),
                            renderCell: (v, isHighlighted) => _BoolCell(
                              value: v.amenities.any(
                                (a) =>
                                    a.toLowerCase().contains('pool') ||
                                    a.toLowerCase().contains('مسبح'),
                              ),
                            ),
                          ),
                          CompareMetricRow(
                            label: tr('listings.compareRowSauna'),
                            icon: Icons.hot_tub_outlined,
                            venues: state.items,
                            bestChoiceId: bestChoiceId,
                            highlightCell: (id) => state.items.firstWhere((e) => e.id == id).amenities.any(
                                (a) => a.toLowerCase().contains('sauna') || a.toLowerCase().contains('steam') || a.toLowerCase().contains('ساونا') || a.toLowerCase().contains('بخار')
                            ),
                            renderCell: (v, isHighlighted) => _BoolCell(
                              value: v.amenities.any(
                                (a) =>
                                    a.toLowerCase().contains('sauna') ||
                                    a.toLowerCase().contains('steam') ||
                                    a.toLowerCase().contains('ساونا') ||
                                    a.toLowerCase().contains('بخار'),
                              ),
                            ),
                          ),
                          CompareMetricRow(
                            label: tr('listings.compareRowTrainer'),
                            icon: Icons.sports_gymnastics_outlined,
                            venues: state.items,
                            bestChoiceId: bestChoiceId,
                            highlightCell: (id) => state.items.firstWhere((e) => e.id == id).amenities.any(
                                (a) => a.toLowerCase().contains('trainer') || a.toLowerCase().contains('pt') || a.toLowerCase().contains('شخصي') || a.toLowerCase().contains('مدرب')
                            ),
                            renderCell: (v, isHighlighted) => _BoolCell(
                              value: v.amenities.any(
                                (a) =>
                                    a.toLowerCase().contains('trainer') ||
                                    a.toLowerCase().contains('pt') ||
                                    a.toLowerCase().contains('شخصي') ||
                                    a.toLowerCase().contains('مدرب'),
                              ),
                            ),
                          ),
                          CompareMetricRow(
                            label: tr('listings.compareRowRating'),
                            icon: Icons.star_outline,
                            venues: state.items,
                            bestChoiceId: bestChoiceId,
                            badgeFor: (id) =>
                                highlights[id]?.contains(
                                      CompareHighlightKey.highestRating,
                                    ) ==
                                    true
                                ? tr('listings.compareBadgeHighest')
                                : null,
                            renderCell: (v, isHighlighted) => Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  v.totalReviews > 0
                                      ? v.averageRating.toStringAsFixed(1)
                                      : tr('common.new'),
                                  style: AppTypography.textBase.copyWith(
                                    color: Colors.white,
                                    fontWeight: AppTypography.fontBold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTopClubCard(
    BuildContext context,
    WidgetRef ref,
    ListingEntity listing,
    bool isBest,
  ) {
    return Container(
      clipBehavior:
          Clip.antiAlias, // Ensures image doesn't overflow rounded corners
      decoration: BoxDecoration(
        color: const Color(0xFF14171A), // Dark card background
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isBest ? AppColors.brand : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Half: Cover Image + Badges Stack
          Stack(
            children: [
              // Image
              SizedBox(
                height: 110,
                width: double.infinity,
                child:
                    listing.mainImageUrl != null &&
                        listing.mainImageUrl!.isNotEmpty
                    ? Image.network(listing.mainImageUrl!, fit: BoxFit.cover)
                    : Container(
                        color: Colors.black26,
                        child: const Icon(
                          Icons.business,
                          color: Colors.white54,
                          size: 40,
                        ),
                      ),
              ),

              // Gradient for better icon visibility
              Container(
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                  ),
                ),
              ),

              // Close Button
              PositionedDirectional(
                top: 8,
                end: 8,
                child: GestureDetector(
                  onTap: () {
                    ref
                        .read(compareControllerProvider.notifier)
                        .removeListing(listing.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              // Best Badge
              if (isBest)
                PositionedDirectional(
                  top: 8,
                  start: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.emoji_events,
                          size: 12,
                          color: Colors.black,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          tr('common.best'),
                          style: AppTypography.textXs.copyWith(
                            color: Colors.black,
                            fontWeight: AppTypography.fontBlack,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          // Bottom Half: Text Details
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Text(
                  listing.name,
                  style: AppTypography.textSm.copyWith(
                    fontWeight: AppTypography.fontBold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                if (listing.totalReviews == 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      border: Border.all(color: AppColors.brand),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tr('common.new'),
                      style: AppTypography.textXs.copyWith(
                        color: AppColors.brand,
                        fontWeight: AppTypography.fontBold,
                      ),
                    ),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        listing.averageRating.toStringAsFixed(1),
                        style: AppTypography.textXs.copyWith(
                          fontWeight: AppTypography.fontBold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.star, size: 12, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        '${listing.totalReviews}',
                        style: AppTypography.textXs.copyWith(
                          color: AppColors.textMuted,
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

  Widget _buildGoldenBanner(BuildContext context, ListingEntity bestChoice) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber.withOpacity(0.3)),
          gradient: LinearGradient(
            // transform: GradientRotation(0.),
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,

            colors: [
              Color.fromARGB(255, 37, 37, 37),
              Color(0xff1C1B1B).withOpacity(0.3),
            ],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('listings.compareBestChoice'),
                    style: AppTypography.textSm.copyWith(
                      fontWeight: AppTypography.fontBold,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      'listings.compareBestChoiceDesc',
                      namedArgs: {'name': bestChoice.name},
                    ),
                    style: AppTypography.textXs.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.emoji_events, color: Colors.amber, size: 32),
          ],
        ),
      ),
    );
  }
}

class _BottomActionButons extends ConsumerWidget {
  const _BottomActionButons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(compareControllerProvider);
    if (state.items.isEmpty) return const SizedBox.shrink();

    final bestChoiceId = pickBestChoiceId(state.items);
    final bestChoice = state.items.firstWhere(
      (element) => element.id == bestChoiceId,
      orElse: () => state.items.first,
    );

    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(25),
        topRight: Radius.circular(25),
      ),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            // border: const Border(top: BorderSide(color: Colors.white12)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color.fromARGB(255, 37, 37, 37).withOpacity(0.7),
                const Color(0xff1C1B1B).withOpacity(0.4),
              ],
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      context.pushNamed(
                        'listing_detail',
                        pathParameters: {
                          'slug': bestChoice.slug ?? bestChoice.id,
                        },
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      tr(
                        'listings.compareViewClubPage',
                        namedArgs: {'name': bestChoice.name},
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.textBase.copyWith(
                        fontWeight: AppTypography.fontBold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: OutlinedButton(
                    onPressed: () {
                      ref.read(compareControllerProvider.notifier).clear();
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E2024),
                      foregroundColor: Colors.white,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      tr('listings.compareClear'),
                      style: AppTypography.textSm.copyWith(
                        fontWeight: AppTypography.fontBold,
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
}

class _BoolCell extends StatelessWidget {
  final bool value;

  const _BoolCell({required this.value});

  @override
  Widget build(BuildContext context) {
    if (value) {
      return const Icon(Icons.check, size: 16, color: AppColors.brand);
    }
    return const Icon(Icons.close, size: 16, color: Colors.white24);
  }
}
