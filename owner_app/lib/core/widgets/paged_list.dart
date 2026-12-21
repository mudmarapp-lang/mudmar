import 'package:flutter/material.dart';
import '../design/owner_widgets.dart';
import '../../l10n/localization.dart';
import '../pagination/paged_controller.dart';
import 'feedback.dart';

class PagedList<T> extends StatelessWidget {
  const PagedList({
    super.key,
    required this.controller,
    required this.itemBuilder,
    this.emptyMessage,
  });
  final PagedController<T> controller;
  final Widget Function(BuildContext, T) itemBuilder;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.items.isEmpty && controller.loading) {
        return OwnerSkeletonList(label: context.l10n.loading);
      }
      if (controller.items.isEmpty && controller.error != null) {
        return StatusView(
          message: failureMessage(context, controller.error),
          onRetry: controller.loadMore,
        );
      }
      return RefreshIndicator(
        onRefresh: controller.refresh,
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            // Demand comes from scrolling, never from automatically fetching pages
            // until the viewport is full. Errors require explicit retry.
            if (notification is ScrollUpdateNotification &&
                notification.metrics.extentAfter < 240 &&
                controller.error == null) {
              controller.loadMore();
            }
            return false;
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: controller.items.length + 1,
            itemBuilder: (context, index) {
              if (index < controller.items.length) {
                return itemBuilder(context, controller.items[index]);
              }
              if (controller.loading) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Semantics(
                    label: context.l10n.loading,
                    liveRegion: true,
                    child: const OwnerSkeletonCard(),
                  ),
                );
              }
              if (controller.error != null) {
                return StatusView(
                  message: failureMessage(context, controller.error),
                  onRetry: controller.loadMore,
                );
              }
              if (controller.items.isEmpty) {
                return StatusView(
                  message: emptyMessage ?? context.l10n.noResults,
                );
              }
              // Also permits demand-driven pagination for large text/short pages.
              if (controller.hasMore) {
                return TextButton(
                  onPressed: controller.loadMore,
                  child: Text(context.l10n.loadMore),
                );
              }
              return const SizedBox(height: 24);
            },
          ),
        ),
      );
    },
  );
}
