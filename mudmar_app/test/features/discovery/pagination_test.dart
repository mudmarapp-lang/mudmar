import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/pagination_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/paged_venue_list.dart';
import '../../support/demo_venue_repository.dart';

Venue venue(int index) => Venue(
  id: '$index',
  name: 'مكان $index',
  district: 'الياسمين',
  price: 299,
  rating: null,
  distance: null,
  image: '',
);

class PageRepository extends DemoVenueRepository {
  final requests = <(String, int)>[];
  final collections = <VenueCollection>[];
  final queries = <VenueQuery>[];
  Completer<VenuePage>? second;
  bool fail = false;
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) async {
    requests.add((query.text, page));
    collections.add(query.collection);
    queries.add(query);
    if (page == 2 && fail) throw Exception('offline');
    if (page == 2 && second != null) return second!.future;
    if (query.text.isNotEmpty) return VenuePage(items: [venue(99)], total: 1);
    return VenuePage(
      items: [
        for (var i = (page - 1) * 10; i < page * 10 && i < 25; i++) venue(i),
      ],
      total: 25,
      nextPage: page < 3 ? page + 1 : null,
    );
  }
}

void main() {
  ProviderContainer container(PageRepository repo) => ProviderContainer(
    overrides: [
      venueRepositoryProvider.overrideWithValue(repo),
      locationPointProvider.overrideWithValue(const GeoPoint(24.8, 46.6)),
    ],
  );
  test(
    'home feed pages retain recommendation and visit-ranking modes',
    () async {
      final repo = PageRepository();
      final c = container(repo);
      addTearDown(c.dispose);
      await c.read(discoveryFeedProvider.future);
      await c.read(discoveryFeedProvider.notifier).loadMore();
      await c.read(mostVisitedFeedProvider.future);
      await c.read(mostVisitedFeedProvider.notifier).loadMore();
      await c.read(homeNearbyFeedProvider.future);
      await c.read(homeNearbyFeedProvider.notifier).loadMore();
      expect(repo.collections, [
        VenueCollection.recommended,
        VenueCollection.recommended,
        VenueCollection.mostVisited,
        VenueCollection.mostVisited,
        VenueCollection.all,
        VenueCollection.all,
      ]);
      expect(repo.requests.map((request) => request.$2), [1, 2, 1, 2, 1, 2]);
      expect(
        repo.queries.every(
          (query) =>
              query.radius ==
                  (query.collection == VenueCollection.all ? 5 : 15) &&
              query.nearby &&
              query.origin?.latitude == 24.8,
        ),
        isTrue,
      );
      await c.read(searchFeedProvider.future);
      expect(repo.queries.last.radius, 5);
    },
  );

  testWidgets('home carousel loads the next API page on horizontal scroll', (
    tester,
  ) async {
    final repo = PageRepository();
    final c = container(repo);
    addTearDown(c.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const MudmarApp()),
    );
    await tester.pumpAndSettle();
    expect(repo.requests.where((request) => request.$2 == 2), isEmpty);
    final horizontal = find.byWidgetPredicate(
      (widget) =>
          widget is ListView && widget.scrollDirection == Axis.horizontal,
    );
    await tester.drag(horizontal.last, const Offset(2500, 0));
    await tester.pumpAndSettle();
    expect(repo.requests.where((request) => request.$2 == 2), isNotEmpty);
  });
  test(
    'fetches first page only, deduplicates appends and stops at last page',
    () async {
      final repo = PageRepository();
      final c = container(repo);
      addTearDown(c.dispose);
      expect((await c.read(searchFeedProvider.future)).items, hasLength(10));
      expect(repo.requests, hasLength(1));
      repo.second = Completer<VenuePage>();
      final first = c.read(searchFeedProvider.notifier).loadMore();
      await c.read(searchFeedProvider.notifier).loadMore();
      expect(repo.requests, hasLength(2));
      repo.second!.complete(
        VenuePage(items: [venue(9), venue(10)], total: 25, nextPage: 3),
      );
      await first;
      expect(c.read(searchFeedProvider).requireValue.items, hasLength(11));
      await c.read(searchFeedProvider.notifier).loadMore();
      expect(c.read(searchFeedProvider).requireValue.nextPage, isNull);
      final count = repo.requests.length;
      await c.read(searchFeedProvider.notifier).loadMore();
      expect(repo.requests, hasLength(count));
    },
  );
  test('page errors preserve results and retry the same page', () async {
    final repo = PageRepository();
    final c = container(repo);
    addTearDown(c.dispose);
    await c.read(searchFeedProvider.future);
    repo.fail = true;
    await c.read(searchFeedProvider.notifier).loadMore();
    expect(c.read(searchFeedProvider).requireValue.items, hasLength(10));
    expect(c.read(searchFeedProvider).requireValue.loadMoreError, isNotNull);
    repo.fail = false;
    await c.read(searchFeedProvider.notifier).loadMore();
    expect(c.read(searchFeedProvider).requireValue.items, hasLength(20));
    expect(repo.requests.map((r) => r.$2), [1, 2, 2]);
  });
  test(
    'query changes discard in-flight pages from the previous query',
    () async {
      final repo = PageRepository();
      final c = container(repo);
      addTearDown(c.dispose);
      final subscription = c.listen(searchFeedProvider, (_, next) {});
      addTearDown(subscription.close);
      await c.read(searchFeedProvider.future);
      repo.second = Completer<VenuePage>();
      final pending = c.read(searchFeedProvider.notifier).loadMore();
      c.read(queryProvider.notifier).update(const VenueQuery(text: 'new'));
      await c.read(searchFeedProvider.future);
      repo.second!.complete(
        VenuePage(items: [venue(10)], total: 25, nextPage: 3),
      );
      await pending;
      expect(c.read(searchFeedProvider).requireValue.items.single.id, '99');
      expect(repo.requests.last, ('new', 1));
    },
  );
  testWidgets(
    'scroll requests the next API page instead of a load-more button',
    (tester) async {
      final repo = PageRepository();
      final c = container(repo);
      addTearDown(c.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const MudmarApp()),
      );
      await tester.pumpAndSettle();
      repo.requests.clear();
      c.read(routerProvider).go('/search');
      await tester.pumpAndSettle();
      expect(repo.requests, hasLength(1));
      expect(find.text('عرض المزيد من النتائج'), findsNothing);
      await tester.drag(find.byType(PagedVenueList), const Offset(0, -2100));
      await tester.pumpAndSettle();
      expect(repo.requests.where((r) => r.$2 == 2), hasLength(1));
      expect(c.read(searchFeedProvider).requireValue.items, hasLength(20));
      expect(tester.takeException(), isNull);
    },
  );
}
