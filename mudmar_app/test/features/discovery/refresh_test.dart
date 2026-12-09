import 'package:mudmar_app/features/discovery/presentation/pagination_controller.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/core/location/location_cache.dart';
import 'package:mudmar_app/core/location/address_service.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/core/design/shimmer.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/ai_sparkles.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/catalog_refresh.dart';
import '../../support/demo_venue_repository.dart';
import 'package:mudmar_app/l10n/localization.dart';

class RefreshRepository extends DemoVenueRepository {
  int clears = 0;
  Completer<List<Venue>>? pending;
  @override
  void clearCache() => clears++;
  @override
  Future<List<Venue>> search(VenueQuery query) =>
      pending?.future ?? super.search(query);
}

class RefreshGps implements LocationService {
  int calls = 0;
  @override
  Future<GeoPoint> current() async {
    calls++;
    throw const LocationFailure(LocationProblem.unavailable);
  }

  @override
  Future<bool> openSettings({required bool app}) async => true;
}

void main() {
  Future<ProviderContainer> launch(
    WidgetTester tester,
    RefreshRepository repo,
    String path,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    final cache = LocationCache();
    await cache.save(
      const ResolvedLocation(GeoPoint(24.8, 46.6), AreaAddress(city: 'الرياض')),
    );
    final container = ProviderContainer(
      overrides: [
        venueRepositoryProvider.overrideWithValue(repo),
        locationCacheProvider.overrideWithValue(cache),
        locationServiceProvider.overrideWithValue(RefreshGps()),
        locationPointProvider.overrideWithValue(const GeoPoint(24.8, 46.6)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MudmarApp()),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go(path);
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('home rows restore their own offsets after the feed reloads', (
    tester,
  ) async {
    final repo = RefreshRepository();
    final container = await launch(tester, repo, '/');
    final horizontalLists = find.byWidgetPredicate(
      (widget) =>
          widget is ListView && widget.scrollDirection == Axis.horizontal,
    );
    ScrollPosition position(Finder list) => tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)).first,
        )
        .position;

    position(horizontalLists.first).jumpTo(90);
    await tester.pumpAndSettle();
    final vertical = find.byKey(const PageStorageKey('discovery-list'));
    position(vertical).jumpTo(250);
    await tester.pumpAndSettle();

    repo.pending = Completer<List<Venue>>();
    container.invalidate(discoveryFeedProvider);
    await tester.pump();
    await tester.pump();
    expect(find.byType(Shimmer), findsOneWidget);
    repo.pending!.complete(DemoVenueRepository.venues);
    await tester.pumpAndSettle();

    expect(position(horizontalLists.first).pixels, closeTo(90, 0.1));
    expect(position(horizontalLists.at(1)).pixels, 0);
    expect(position(vertical).pixels, closeTo(250, 0.1));
    expect(tester.takeException(), isNull);
  });

  for (final path in ['/', '/search', '/nearby']) {
    testWidgets(
      'pull $path clears cache and shows shimmer until data arrives',
      (tester) async {
        final repo = RefreshRepository();
        final container = await launch(tester, repo, path);
        final query = container.read(queryProvider);
        final gps = container.read(locationServiceProvider) as RefreshGps;
        expect(gps.calls, 0);
        repo.pending = Completer<List<Venue>>();
        await tester.drag(find.byType(CatalogRefresh), const Offset(0, 400));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(repo.clears, 1);
        expect(gps.calls, 1);
        expect(find.byType(Shimmer), findsOneWidget);
        repo.pending!.complete(DemoVenueRepository.venues);
        await tester.pumpAndSettle();
        expect(find.byType(Shimmer), findsNothing);
        expect(container.read(queryProvider), same(query));
        expect(tester.takeException(), isNull);
        if (path == '/') expect(find.text('مساعد مضمار'), findsNothing);
      },
    );
  }
  testWidgets('short categories list supports pull to refresh', (tester) async {
    final repo = RefreshRepository();
    await launch(tester, repo, '/categories');
    await tester.drag(find.byType(CatalogRefresh), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(repo.clears, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('failed refresh renders retry and recovers', (tester) async {
    final repo = RefreshRepository();
    await launch(tester, repo, '/search');
    repo.pending = Completer<List<Venue>>();
    await tester.drag(find.byType(CatalogRefresh), const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    repo.pending!.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.byType(Shimmer), findsNothing);
    repo.pending = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'), findsNothing);
  });
  testWidgets(
    'glow fades while sparkles stay still and respects reduced motion',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('ar'),
          home: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [AiGlow(), AiSparkles()],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final fade = find.descendant(
        of: find.byType(AiGlow),
        matching: find.byType(FadeTransition),
      );
      final first = tester.widget<FadeTransition>(fade).opacity.value;
      final sparkleBounds = tester.getRect(find.byType(AiSparkles));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(
        tester.widget<FadeTransition>(fade).opacity.value,
        greaterThan(first),
      );
      expect(tester.getRect(find.byType(AiSparkles)), sparkleBounds);
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );
  testWidgets('shimmer respects reduced motion', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('ar'),
        home: Shimmer(child: SizedBox(width: 100, height: 50)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ShaderMask), findsOneWidget);
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
