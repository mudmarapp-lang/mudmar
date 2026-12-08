import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/design/app_theme.dart';
import '../features/discovery/presentation/home_screen.dart';
import '../features/discovery/presentation/search_screen.dart';
import '../features/discovery/presentation/browse_screens.dart';
import '../features/discovery/presentation/location_picker_screen.dart';
import '../features/discovery/presentation/discovery_controller.dart';
import '../features/discovery/presentation/place_screen.dart';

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
        path: '/places/:id',
        builder: (_, state) => PlaceScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/location',
        builder: (_, state) => const LocationPickerScreen(),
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
    // A just-confirmed manual location should survive returning from the picker.
    if (path != previous &&
        previous != '/location' &&
        _locationScreens.contains(path)) {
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
    return MaterialApp.router(
      title: 'مضمار',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
