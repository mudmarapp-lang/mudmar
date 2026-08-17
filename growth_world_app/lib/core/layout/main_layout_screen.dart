import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:persistent_bottom_nav_bar_v2/persistent_bottom_nav_bar_v2.dart';
import '../theme/app_colors.dart';
import '../providers/app_mode_provider.dart';

class MainLayoutScreen extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainLayoutScreen({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Force rebuild when locale changes
    context.locale;

    final appMode = ref.watch(appModeProvider);

    final userTabs = [
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.home),
          inactiveIcon: const Icon(Icons.home_outlined),
          title: tr('nav.home'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.subscriptions),
          inactiveIcon: const Icon(Icons.subscriptions_outlined),
          title: tr('profile.mySubscriptions'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.compare_arrows),
          inactiveIcon: const Icon(Icons.compare_arrows_outlined),
          title: tr('nav.compare'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.person),
          inactiveIcon: const Icon(Icons.person_outline),
          title: tr('nav.account'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
    ];

    final ownerTabs = [
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.dashboard),
          inactiveIcon: const Icon(Icons.dashboard_outlined),
          title: tr('owner.dashboard'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.list_alt),
          inactiveIcon: const Icon(Icons.list_alt_outlined),
          title: tr('owner.listings'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(
            Icons.add_circle_outline_rounded,
            color: AppColors.cardBg,
          ),
          title: tr('owner.add'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.compare_arrows),
          inactiveIcon: const Icon(Icons.compare_arrows_outlined),
          title: tr('nav.compare'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.person),
          inactiveIcon: const Icon(Icons.person_outline),
          title: tr('nav.account'),
          activeForegroundColor: AppColors.brand,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
    ];

    final adminTabs = [
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.dashboard_customize),
          inactiveIcon: const Icon(Icons.dashboard_customize_outlined),
          title: tr('admin.dashboard'),
          activeForegroundColor: Colors.amber, // Touch of gold for Admin
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.people),
          inactiveIcon: const Icon(Icons.people_outline),
          title: tr('admin.users'),
          activeForegroundColor: Colors.amber,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.fact_check),
          inactiveIcon: const Icon(Icons.fact_check_outlined),
          title: tr('admin.content'),
          activeForegroundColor: Colors.amber,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.settings),
          inactiveIcon: const Icon(Icons.settings_outlined),
          title: tr('admin.settings'),
          activeForegroundColor: Colors.amber,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
      PersistentRouterTabConfig(
        item: ItemConfig(
          icon: const Icon(Icons.person),
          inactiveIcon: const Icon(Icons.person_outline),
          title: tr('nav.account'),
          activeForegroundColor: Colors.amber,
          inactiveForegroundColor: AppColors.textMuted,
        ),
      ),
    ];

    return PersistentTabView.router(
      navigationShell: navigationShell,
      backgroundColor: AppColors.pageBg,
      navBarOverlap: const NavBarOverlap.full(),
      tabs: appMode == AppMode.owner
          ? ownerTabs
          : (appMode == AppMode.admin ? adminTabs : userTabs),
      navBarBuilder: (navBarConfig) {
        // Intercept taps for the 'Add' button in Owner Mode to push full screen
        final customNavBarConfig = navBarConfig.copyWith(
          onItemSelected: (index) {
            if (appMode == AppMode.owner && index == 2) {
              context.pushNamed('listing_editor_new');
            } else {
              navBarConfig.onItemSelected(index);
            }
          },
        );

        return appMode == AppMode.owner
            ? Style13BottomNavBar(
                navBarConfig: customNavBarConfig,
                navBarDecoration: NavBarDecoration(
                  color: AppColors.cardBg.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(24),
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  border: Border.all(
                    color: AppColors.cardBorder.withOpacity(0.5),
                    width: 1.0,
                  ),
                ),
              )
            : appMode == AppMode.admin
            ? Style1BottomNavBar(
                navBarConfig: customNavBarConfig,
                navBarDecoration: NavBarDecoration(
                  color: AppColors.cardBg.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(24),
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  border: Border.all(
                    color: Colors.amber.withOpacity(
                      0.5,
                    ), // Touch of gold on border
                    width: 1.0,
                  ),
                ),
              )
            : Style1BottomNavBar(
                navBarConfig: customNavBarConfig,
                navBarDecoration: NavBarDecoration(
                  color: AppColors.cardBg.withOpacity(0.7),
                  // borderRadius: BorderRadius.circular(24),
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  border: Border.all(
                    color: AppColors.cardBorder.withOpacity(0.5),
                    width: 1.0,
                  ),
                ),
              );
      },
    );
  }
}
