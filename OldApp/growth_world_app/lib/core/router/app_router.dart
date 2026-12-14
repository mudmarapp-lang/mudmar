import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_step1_screen.dart';
import '../../features/auth/presentation/screens/register_step2_screen.dart';
import '../../features/auth/presentation/screens/register_step3_screen.dart';
import '../../features/listings/presentation/screens/listing_detail_screen.dart';
import '../../features/listings/presentation/screens/search_screen.dart';
import '../../features/listings/presentation/screens/search_map_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/security_screen.dart';
import '../../features/owner_dashboard/presentation/screens/owner_dashboard_screen.dart';
import '../../features/owner_dashboard/presentation/screens/owner_listings_screen.dart';
import '../../features/owner_dashboard/presentation/screens/add_listing_step1_screen.dart';
import '../../features/owner_dashboard/presentation/screens/add_listing_step2_screen.dart';
import '../../features/owner_dashboard/presentation/screens/add_listing_step3_screen.dart';
import '../../features/owner_dashboard/presentation/screens/add_listing_step4_screen.dart';
import '../../features/owner_dashboard/presentation/screens/listing_images_screen.dart';
import '../../features/compare/presentation/screens/compare_screen.dart';
import '../../features/favorites/presentation/screens/favorites_screen.dart';
import '../../features/subscriptions/presentation/screens/subscriptions_screen.dart';
import '../../features/subscriptions/presentation/screens/checkout_screen.dart';
import '../../features/subscriptions/presentation/screens/booking_success_screen.dart';
import '../../features/subscriptions/presentation/screens/owner_subscriptions_screen.dart';
import '../../features/listings/domain/entities/listing_entity.dart';
import '../../features/reviews/presentation/screens/write_review_screen.dart';
import '../../features/reviews/presentation/screens/owner_reviews_screen.dart';
import '../di/auth_state_provider.dart';
import '../providers/app_mode_provider.dart';
import '../layout/main_layout_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/admin/presentation/screens/admin_overview_screen.dart';
import '../../features/admin/presentation/screens/admin_users_screen.dart';
import '../../features/admin/presentation/screens/admin_content_screen.dart';
import '../../features/admin/presentation/screens/admin_settings_screen.dart';
import '../../features/admin/presentation/screens/admin_audit_log_screen.dart';
import '../../features/admin/presentation/screens/admin_subscriptions_screen.dart';
import '../../features/admin/presentation/screens/admin_create_listing_screen.dart';
import 'router_guard.dart';

CustomTransitionPage buildStepTransitionPage({
  required BuildContext context, 
  required GoRouterState state, 
  required Widget child,
}) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeInOut).animate(animation),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.05, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        ),
      );
    },
    transitionDuration: const Duration(milliseconds: 400),
  );
}


// Dummy placeholder screen until actual screens are implemented
class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('Placeholder for $title')),
    );
  }
}

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this.ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(appModeProvider, (_, __) => notifyListeners());
  }
  final Ref ref;
}

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final appMode = ref.read(appModeProvider);
      return RouterGuard.redirect(context, state, authState, appMode);
    },
    routes: [
      // ---------------------------------------------------------
      // PUBLIC ROUTES (With Bottom Nav - USER MODE)
      // ---------------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainLayoutScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/memberships',
                name: 'subscriptions',
                builder: (context, state) => const SubscriptionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/compare',
                name: 'compare',
                builder: (context, state) => const CompareScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: 'account_tab',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      // ---------------------------------------------------------
      // OWNER ROUTES (With Bottom Nav - OWNER MODE)
      // ---------------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainLayoutScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner',
                name: 'owner_dashboard',
                builder: (context, state) => const OwnerDashboardScreen(),
                routes: [
                  GoRoute(
                    path: 'subscriptions',
                    name: 'owner_subscriptions',
                    builder: (context, state) => const OwnerSubscriptionsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/listings',
                name: 'owner_listings',
                builder: (context, state) => const OwnerListingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/add_placeholder',
                name: 'add_placeholder',
                builder: (context, state) => const SizedBox(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/compare',
                name: 'owner_compare',
                builder: (context, state) => const CompareScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/profile',
                name: 'owner_account_tab',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      // ---------------------------------------------------------
      // ADMIN ROUTES (With Bottom Nav - ADMIN MODE)
      // ---------------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainLayoutScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                name: 'admin_dashboard',
                builder: (context, state) => AdminOverviewScreen(),
                routes: [
                  GoRoute(
                    path: 'subscriptions',
                    name: 'admin_subscriptions',
                    builder: (context, state) => const AdminSubscriptionsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/users',
                name: 'admin_users',
                builder: (context, state) => const AdminUsersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/content',
                name: 'admin_content',
                builder: (context, state) {
                  final tab = state.uri.queryParameters['tab'];
                  return AdminContentScreen(
                    key: ValueKey(tab),
                    initialTabIndex: tab == 'reviews' ? 1 : 0,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/settings',
                name: 'admin_settings',
                builder: (context, state) => const AdminSettingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/profile',
                name: 'admin_account_tab',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/audit',
        name: 'admin_audit',
        builder: (context, state) => const AdminAuditLogScreen(),
      ),
      GoRoute(
        path: '/admin/content/edit/:id',
        name: 'admin_edit_listing',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          return AdminCreateListingScreen(listingId: id);
        },
      ),
      GoRoute(
        path: '/admin/content/images/:id',
        name: 'admin_manage_images',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ListingImagesScreen(listingId: id, isAdmin: true);
        },
      ),
      // ---------------------------------------------------------
      // SHARED ACCOUNT SUB-ROUTES
      // ---------------------------------------------------------
      GoRoute(
        path: '/owner/listings/new',
        name: 'listing_editor_new',
        pageBuilder: (context, state) => buildStepTransitionPage(
          context: context, state: state, child: const AddListingStep1Screen(),
        ),
      ),
      GoRoute(
        path: '/owner/listings/new/step2',
        name: 'listing_editor_step2',
        pageBuilder: (context, state) => buildStepTransitionPage(
          context: context, state: state, child: const AddListingStep2Screen(),
        ),
      ),
      GoRoute(
        path: '/owner/listings/new/step3',
        name: 'listing_editor_step3',
        pageBuilder: (context, state) => buildStepTransitionPage(
          context: context, state: state, child: const AddListingStep3Screen(),
        ),
      ),
      GoRoute(
        path: '/owner/listings/new/step4',
        name: 'listing_editor_step4',
        pageBuilder: (context, state) => buildStepTransitionPage(
          context: context, state: state, child: const AddListingStep4Screen(),
        ),
      ),
      GoRoute(
        path: '/owner/listings/:id/images',
        name: 'listing_editor_images',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ListingImagesScreen(listingId: id);
        },
      ),
      GoRoute(
        path: '/account/edit-profile',
        name: 'edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/account/security',
        name: 'security',
        builder: (context, state) => const SecurityScreen(),
      ),
      GoRoute(
        path: '/listings/:listingId/review',
        name: 'write_review',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return WriteReviewScreen(
            listingId: state.pathParameters['listingId']!,
            listingName: extra?['name']?.toString() ?? '',
            listingSlug: extra?['slug']?.toString() ?? '',
          );
        },
      ),
      GoRoute(
        path: '/owner/reviews',
        name: 'owner_reviews',
        builder: (context, state) => const OwnerReviewsScreen(),
      ),
      GoRoute(
        path: '/account/favorites',
        name: 'favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),

      // ---------------------------------------------------------
      // OTHER PUBLIC ROUTES
      // ---------------------------------------------------------
      GoRoute(
        path: '/search',
        name: 'search',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final category = extra?['category'] as String?;
          final initialLocation = extra?['location'] as LatLng?;
          final initialRadius = extra?['radius'] as double?;
          return SearchScreen(
            category: category,
            initialLocation: initialLocation,
            initialRadius: initialRadius,
          );
        },
      ),
      GoRoute(
        path: '/search/map',
        name: 'search_map',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final initialLocation = extra?['initialLocation'] as LatLng?;
          final initialRadius = extra?['initialRadius'] as double?;
          return SearchMapScreen(
            initialLocation: initialLocation,
            initialRadius: initialRadius,
          );
        },
      ),
      GoRoute(
        path: '/listings/:slug',
        name: 'listing_detail',
        builder: (context, state) {
          final slug = state.pathParameters['slug'];
          log('[GoRouter] listing_detail: $slug');
          return ListingDetailScreen(slugOrId: slug!);
        },
      ),
      GoRoute(
        path: '/help',
        name: 'help',
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Help Page'),
      ),

      // ---------------------------------------------------------
      // AUTH ROUTES (Guest only)
      // ---------------------------------------------------------
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterStep1Screen(),
      ),
      GoRoute(
        path: '/register/verify',
        name: 'register_verify',
        builder: (context, state) {
          final email = state.extra as String?;
          return RegisterStep2Screen(email: email ?? '');
        },
      ),
      GoRoute(
        path: '/register/account-type',
        name: 'register_account_type',
        builder: (context, state) => const RegisterStep3Screen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot_password',
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Forgot Password Page'),
      ),

      // ---------------------------------------------------------
      // PROTECTED ROUTES (Requires Auth)
      // ---------------------------------------------------------
      GoRoute(
        path: '/listings/:slug/checkout',
        name: 'venue_checkout',
        redirect: (context, state) {
          if (state.extra is! ListingEntity) {
            final slug = state.pathParameters['slug'] ?? '';
            return '/listings/$slug';
          }
          return null;
        },
        builder: (context, state) {
          final listing = state.extra as ListingEntity;
          return CheckoutScreen(listing: listing);
        },
      ),
      GoRoute(
        path: '/booking/success',
        name: 'booking_success',
        builder: (context, state) => const BookingSuccessScreen(),
      ),
      GoRoute(
        path: '/owner/listings/:id/edit',
        name: 'listing_editor_edit',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          return _PlaceholderScreen(title: 'Edit Listing: $id');
        },
      ),

    ],
  );
});
