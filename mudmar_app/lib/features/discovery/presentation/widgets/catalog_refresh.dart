import '../../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design/app_theme.dart';
import '../discovery_controller.dart';

/// Clear the repository cache before refreshing so a pull fetches fresh prices,
/// opening hours and categories, not just a cached detail response.
Future<void> refreshCatalog(
  WidgetRef ref,
  Future<void> Function() reload,
) async {
  ref.read(venueRepositoryProvider).clearCache();
  try {
    await reload();
  } catch (_) {
    // Async providers expose failures through the existing retry UI.
  }
}

class CatalogRefresh extends StatelessWidget {
  const CatalogRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });
  final Future<void> Function() onRefresh;
  final Widget child;
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: AppColors.brand,
    backgroundColor: AppColors.paper,
    semanticsLabel: context.l10n.refreshPlaces,
    onRefresh: onRefresh,
    // Horizontal category/carousel scrolls must never trigger a refresh.
    notificationPredicate: (notification) =>
        notification.depth == 0 && notification.metrics.axis == Axis.vertical,
    child: child,
  );
}
