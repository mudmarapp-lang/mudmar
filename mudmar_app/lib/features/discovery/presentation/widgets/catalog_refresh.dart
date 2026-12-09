import '../../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design/app_theme.dart';
import '../discovery_controller.dart';

/// Refresh GPS before reloading catalogs so a pull uses the latest origin.
Future<void> refreshCatalog(
  WidgetRef ref,
  Future<void> Function() reload,
) async {
  ref.read(venueRepositoryProvider).clearCache();
  ref.invalidate(amenitiesProvider);
  ref.invalidate(categoriesProvider);
  try {
    await ref.read(locationProvider.notifier).locate();
    if (!ref.context.mounted) return;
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
