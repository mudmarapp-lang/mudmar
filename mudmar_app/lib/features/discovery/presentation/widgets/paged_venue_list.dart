import '../../../../l10n/localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../core/design/shimmer.dart';
import '../pagination_controller.dart';
import 'venue_card.dart';

class PagedVenueList extends StatefulWidget {
  const PagedVenueList({
    super.key,
    required this.feed,
    required this.onLoadMore,
    this.nearby = false,
  });
  final VenueFeed feed;
  final Future<void> Function() onLoadMore;
  final bool nearby;
  @override
  State<PagedVenueList> createState() => _PagedVenueListState();
}

class _PagedVenueListState extends State<PagedVenueList> {
  final _scroll = ScrollController(keepScrollOffset: false);
  bool _checkScheduled = false;
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_queueCheck);
  }

  @override
  void didUpdateWidget(covariant PagedVenueList oldWidget) {
    super.didUpdateWidget(oldWidget);
    _queueCheck();
  }

  void _queueCheck() {
    if (_checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (!mounted ||
          !_scroll.hasClients ||
          !_scroll.position.hasContentDimensions) {
        return;
      }
      if (_scroll.position.extentAfter < 400 &&
          widget.feed.nextPage != null &&
          !widget.feed.loadingMore &&
          widget.feed.loadMoreError == null) {
        unawaited(widget.onLoadMore());
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) _queueCheck();
          return false;
        },
        child: ListView.separated(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          itemCount:
              widget.feed.items.length + (widget.feed.nextPage == null ? 0 : 1),
          separatorBuilder: (_, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            if (index < widget.feed.items.length) {
              return VenueCard(widget.feed.items[index], nearby: widget.nearby);
            }
            if (widget.feed.loadMoreError != null) {
              return TextButton.icon(
                onPressed: widget.onLoadMore,
                icon: const Icon(Icons.refresh),
                label: Text(context.l10n.unableToLoadMoreTryAgain),
              );
            }
            if (!widget.feed.loadingMore) return const SizedBox(height: 32);
            return Semantics(
              label: context.l10n.loadingMorePlaces,
              liveRegion: true,
              child: Shimmer(
                child: Container(
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            );
          },
        ),
      );
}
