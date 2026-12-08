import '../../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/auth_sheet.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../core/design/design_asset.dart';

class DiscoveryShell extends StatelessWidget {
  const DiscoveryShell({
    super.key,
    required this.child,
    this.navigation = true,
  });
  final Widget child;
  final bool navigation;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(bottom: false, child: child),
    bottomNavigationBar: navigation ? const DiscoveryNavigation() : null,
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(
    this.title, {
    super.key,
    this.subtitle,
    this.back = true,
    this.bottomPadding = 20,
  });
  final String title;
  final String? subtitle;
  final bool back;
  final double bottomPadding;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(24, 24, 12, bottomPadding),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (back)
          IconButton(
            tooltip: context.l10n.back,
            onPressed: () => context.canPop() ? context.pop() : context.go('/'),
            icon: const DesignAsset('4_43_imgIconArrowRight'),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class DiscoveryNavigation extends StatelessWidget {
  const DiscoveryNavigation({super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 76,
        child: Row(
          children: [
            _tab(
              context,
              context.l10n.discover,
              '4_37_imgIconHouse',
              () => context.go('/'),
              active:
                  !GoRouterState.of(context).uri.path.startsWith('/profile') &&
                  !{
                    '/map',
                    '/compare',
                  }.contains(GoRouterState.of(context).uri.path),
            ),
            _tab(
              context,
              context.l10n.compare,
              '4_37_imgIconGitCompareArrows',
              () => context.go('/compare'),
              active: GoRouterState.of(context).uri.path == '/compare',
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: context.l10n.map,
                child: InkWell(
                  onTap: () => context.go('/map'),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.brand,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Center(
                          child: DesignAsset(
                            '4_37_imgIconMapPinInverse',
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        context.l10n.map,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _tab(
              context,
              context.l10n.myBookings,
              '4_37_imgIconDumbbell',
              () => requireAuth(context, () => context.go('/profile/bookings')),
              active: GoRouterState.of(context).uri.path == '/profile/bookings',
            ),
            _tab(
              context,
              context.l10n.myAccount,
              '4_37_imgIconUserRound',
              () => requireAuth(context, () => context.go('/profile')),
              active:
                  GoRouterState.of(context).uri.path.startsWith('/profile') &&
                  GoRouterState.of(context).uri.path != '/profile/bookings',
            ),
          ],
        ),
      ),
    ),
  );
  Widget _tab(
    BuildContext context,
    String label,
    String asset,
    VoidCallback onTap, {
    bool active = false,
  }) => Expanded(
    child: Semantics(
      button: true,
      label: label,
      selected: active,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: active ? 1 : .46,
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DesignAsset(asset, size: 20),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class InformationRow extends StatelessWidget {
  const InformationRow({
    super.key,
    required this.title,
    required this.detail,
    required this.onTap,
    this.center = false,
  });
  final String title, detail;
  final VoidCallback onTap;
  final bool center;
  @override
  Widget build(BuildContext context) => Material(
    color: center ? AppColors.paper : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 75),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(detail, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ),
  );
}
