import '../features/auth/push_notifications.dart';
import '../l10n/localization.dart';
import 'package:flutter/material.dart';
import '../features/ai/ai_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/design/app_theme.dart';
import '../features/memberships/checkout_screen.dart';
import '../features/memberships/slot_checkout_screen.dart';
import '../features/memberships/membership_screens.dart';
import '../features/memberships/membership.dart';
import '../features/profile/profile_screens.dart';
import '../features/profile/profile_lists.dart';
import '../features/compare/compare_screen.dart';
import '../features/reviews/review_screens.dart';
import '../features/discovery/presentation/map_screen.dart';
import '../features/discovery/presentation/map_filters.dart';
import '../features/discovery/presentation/location_permission_screen.dart';
import '../features/discovery/presentation/home_screen.dart';
import '../features/discovery/presentation/search_screen.dart';
import '../features/discovery/presentation/browse_screens.dart';
import '../features/discovery/presentation/discovery_controller.dart';
import '../features/discovery/presentation/place_screen.dart';
import '../features/discovery/domain/venue.dart';

final startupLocationProvider = FutureProvider<void>((ref) async {
  // Start after the app's first build so permission prompts have an active UI.
  await Future<void>.delayed(Duration.zero);
  if (ref.mounted) {
    await ref.read(locationProvider.notifier).locate(preserveSelection: true);
  }
});

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/slot-checkout',
        builder: (_, state) => state.extra is SlotCheckout
            ? SlotCheckoutScreen(selection: state.extra as SlotCheckout)
            : const BookingsScreen(),
      ),
      GoRoute(path: '/ai', builder: (_, _) => const AiScreen()),
      GoRoute(
        path: '/checkout',
        builder: (_, state) => state.extra is MembershipCheckout
            ? CheckoutScreen(selection: state.extra as MembershipCheckout)
            : const BookingsScreen(),
      ),
      GoRoute(
        path: '/memberships/:id',
        builder: (_, state) =>
            MembershipScreen(id: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'submitted',
            builder: (_, state) => MembershipScreen(
              id: state.pathParameters['id']!,
              submitted: state.extra is Membership
                  ? state.extra as Membership
                  : null,
            ),
          ),
          GoRoute(
            path: 'access',
            builder: (_, state) =>
                MembershipScreen(id: state.pathParameters['id']!, access: true),
          ),
        ],
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const ProfileScreen(),
        routes: [
          GoRoute(
            path: 'favorites',
            builder: (_, _) => const FavoritesScreen(),
          ),
          GoRoute(path: 'bookings', builder: (_, _) => const BookingsScreen()),
          for (final section in [
            'personal',
            'security',
            'notifications',
            'language',
          ])
            GoRoute(
              path: section,
              builder: (_, _) => ProfileScreen(section: section),
            ),
        ],
      ),
      GoRoute(
        path: '/compare',
        builder: (_, state) => CompareScreen(
          initialVenues: state.extra is List<Venue>
              ? state.extra as List<Venue>
              : const [],
        ),
      ),
      GoRoute(path: '/map', builder: (_, _) => const MapScreen()),
      GoRoute(path: '/filters', builder: (_, _) => const MapFiltersScreen()),
      GoRoute(
        path: '/location-permission',
        builder: (_, _) => const LocationPermissionScreen(),
      ),
      GoRoute(
        path: '/places/:id',
        builder: (_, state) => PlaceScreen(id: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'reviews',
            builder: (_, state) =>
                ReviewsScreen(placeId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'write',
                builder: (_, state) => WriteReviewScreen(
                  placeId: state.pathParameters['id']!,
                  placeName: state.extra is String
                      ? state.extra as String
                      : null,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'packages',
            pageBuilder: (_, state) => PlacePackagesPage(
              key: state.pageKey,
              id: state.pathParameters['id']!,
              initialPlace: state.extra is Venue ? state.extra as Venue : null,
            ),
          ),
          for (final section in ['gallery', 'branches', 'facilities'])
            GoRoute(
              path: section,
              builder: (_, state) => PlaceScreen(
                id: state.pathParameters['id']!,
                section: section,
                initialPlace: state.extra is Venue
                    ? state.extra as Venue
                    : null,
              ),
            ),
        ],
      ),

      GoRoute(path: '/', builder: (_, state) => const HomeScreen()),
      GoRoute(
        path: '/search',
        builder: (_, state) =>
            SearchScreen(previewState: state.uri.queryParameters['state']),
      ),
      GoRoute(path: '/nearby', builder: (_, state) => const NearbyScreen()),
      GoRoute(
        path: '/categories',
        builder: (_, state) => const CategoriesScreen(),
      ),
      GoRoute(path: '/sort', builder: (_, state) => const SortScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class MudmarApp extends ConsumerStatefulWidget {
  const MudmarApp({super.key});
  @override
  ConsumerState<MudmarApp> createState() => _MudmarAppState();
}

class _MudmarAppState extends ConsumerState<MudmarApp>
    with WidgetsBindingObserver {
  late final GoRouter _router;
  late String _lastPath;
  static const _locationScreens = {
    '/',
    '/search',
    '/nearby',
    '/categories',
    '/sort',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router = ref.read(routerProvider);
    _lastPath = _router.routeInformationProvider.value.uri.path;
    _router.routeInformationProvider.addListener(_onRouteChanged);
  }

  void _onRouteChanged() {
    final path = _router.routeInformationProvider.value.uri.path;
    final previous = _lastPath;
    _lastPath = path;
    if (path != previous && _locationScreens.contains(path)) {
      _refreshLocation();
    }
  }

  void _refreshLocation() {
    Future<void>.delayed(Duration.zero, () async {
      if (mounted) {
        await ref
            .read(locationProvider.notifier)
            .locate(preserveSelection: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshLocation();
  }

  @override
  void dispose() {
    _router.routeInformationProvider.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(startupLocationProvider);
    ref.watch(pushNotificationsProvider);
    ref.listen(bookingTapsProvider, (_, next) {
      next.whenData((id) {
        ref.invalidate(membershipProvider(id));
        _router.go('/memberships/$id');
      });
    });
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.mudmar,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
