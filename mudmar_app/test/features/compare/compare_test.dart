import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/compare/compare_controller.dart';
import 'package:mudmar_app/features/compare/compare_screen.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import '../../support/demo_venue_repository.dart';
import 'package:mudmar_app/l10n/localization.dart';

final testL10n = lookupAppLocalizations(const Locale('ar'));

Venue place(String id, {int price = 299, String unit = 'شهر'}) => Venue(
  id: id,
  name:
      {'a': 'وقت اللياقة', 'b': 'بيور جيم', 'c': 'هلا فتنس'}[id] ?? 'نادي $id',
  district: 'الياسمين',
  price: price,
  priceUnit: unit,
  rating: 4.8,
  distance: null,
  image: 'assets/design/4_43_imgGymPhoto.png',
);

class PagedRepository extends DemoVenueRepository {
  final calls = <({String text, int page, int size})>[];
  final stale = Completer<VenuePage>();
  bool delayed = false;
  bool failOnce = false;
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) async {
    calls.add((text: query.text, page: page, size: perPage));
    if (failOnce) {
      failOnce = false;
      throw Exception('offline');
    }
    if (delayed && query.text == 'قديم') return stale.future;
    return VenuePage(
      items: List.generate(
        10,
        (i) => place(
          query.text.isEmpty && page == 1 && i < 3
              ? ['a', 'b', 'c'][i]
              : '${query.text}-$page-$i',
        ),
      ),
      total: 20,
      nextPage: page == 1 ? 2 : null,
    );
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('ThmanyahSans')
          ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
          ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf')))
        .load();
  });
  test(
    'selection is bounded, unique, and replacement preserves the other slot',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(comparisonProvider.notifier);
      controller.select(place('a'));
      controller.select(place('a'));
      controller.select(place('b'));
      controller.select(place('c'));
      expect(container.read(comparisonProvider).map((p) => p.id), ['a', 'b']);
      controller.select(place('c'), slot: 0);
      expect(container.read(comparisonProvider).map((p) => p.id), ['c', 'b']);
      controller.select(place('a'), slot: 1);
      expect(container.read(comparisonProvider).map((p) => p.id), ['c', 'a']);
    },
  );
  test(
    'selection clears after leaving while details remain independent',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final screen = container.listen(comparisonProvider, (_, _) {});
      container.read(comparisonProvider.notifier).replace([
        place('a'),
        place('b'),
      ]);
      expect(container.read(comparisonProvider), hasLength(2));
      screen.close();
      await container.pump();
      expect(container.read(comparisonProvider), isEmpty);
    },
  );

  test('summary uses selected names and comparable billing periods', () {
    expect(
      comparisonSummary(place('c', price: 249), place('a'), testL10n),
      contains('هلا فتنس أوفر بـ ٥٠'),
    );
    expect(
      comparisonSummary(
        place('a'),
        place('b', price: 249, unit: 'سنة'),
        testL10n,
      ),
      isNot(contains('أوفر')),
    );
  });

  Future<ProviderContainer> launch(
    WidgetTester tester, {
    Widget? child,
    double width = 390,
    List<Venue> selected = const [],
    PagedRepository? repository,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 20);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final container = ProviderContainer(
      overrides: [
        venueRepositoryProvider.overrideWithValue(
          repository ?? PagedRepository(),
        ),
        for (final p in {
          for (final v in [place('a'), place('b'), place('c'), ...selected])
            v.id: v,
        }.values)
          comparisonDetailsProvider(p.id).overrideWith(
            (_) async => (place: p, branches: p.id == 'a' ? 3 : 5),
          ),
      ],
    );
    addTearDown(container.dispose);
    for (final p in selected) {
      container.read(comparisonProvider.notifier).select(p);
    }
    final router = GoRouter(
      initialLocation: '/compare',
      routes: [
        GoRoute(
          path: '/compare',
          builder: (_, _) => child ?? const CompareScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/design/4_43_imgGymPhoto.png'),
        tester.element(find.byType(MaterialApp)),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('COMPARE_CAPTURES')) return;
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('/tmp/mudmar-compare').createSync(recursive: true);
      File(
        '/tmp/mudmar-compare/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
    'empty state opens paginated picker; navigation state is selected',
    (tester) async {
      final repo = PagedRepository();
      await launch(tester, repository: repo);
      await capture(tester, 'empty');
      expect(find.text('قارن قبل ما تختار'), findsOneWidget);
      expect(find.text(testL10n.packagePrice), findsOneWidget);
      expect(find.text(testL10n.facilities), findsOneWidget);
      expect(find.text(testL10n.rating), findsOneWidget);
      expect(repo.calls, isEmpty);
      await tester.tap(find.text('اختر المكان الأول'));
      await tester.pumpAndSettle();
      expect(repo.calls.length, 1);
      expect(repo.calls.single.size, 10);
      await capture(tester, 'picker');
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(repo.calls.map((c) => c.page), [1, 2]);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'search ignores stale responses and preserves text on subsequent pages',
    (tester) async {
      final repo = PagedRepository()..delayed = true;
      await launch(tester, repository: repo, child: DiscoveryPickerHarness());
      await tester.enterText(find.byType(TextField), 'قديم');
      await tester.pump(const Duration(milliseconds: 301));
      await tester.enterText(find.byType(TextField), 'جديد');
      await tester.pump(const Duration(milliseconds: 301));
      await tester.pumpAndSettle();
      repo.stale.complete(VenuePage(items: [place('stale')], total: 1));
      await tester.pumpAndSettle();
      expect(find.textContaining('نادي stale'), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(repo.calls.last.text, 'جديد');
      expect(repo.calls.last.page, 2);
    },
  );
  testWidgets(
    'picker retries errors and opens results after the second selection',
    (tester) async {
      final repo = PagedRepository()..failOnce = true;
      final container = await launch(tester, repository: repo);
      await tester.tap(find.text('اختر المكان الأول'));
      await tester.pumpAndSettle();
      expect(find.text('تعذر تحميل الأماكن.'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('select-place-a')));
      await tester.pumpAndSettle();
      expect(container.read(comparisonProvider).single.id, 'a');
      expect(find.text('أضف المكان الثاني'), findsOneWidget);
      await capture(tester, 'second-place');
      await tester.tap(find.byKey(const ValueKey('select-place-b')));
      await tester.pumpAndSettle();
      expect(container.read(comparisonProvider).map((p) => p.id), ['a', 'b']);
      expect(find.byType(ComparisonResults), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'results replace either slot, preserve cancellation and render at 320px',
    (tester) async {
      final container = await launch(
        tester,
        selected: [place('a'), place('b', price: 249)],
      );
      await capture(tester, 'results');
      await tester.tap(find.text('تغيير').first);
      await tester.pumpAndSettle();
      await capture(tester, 'replacement');
      expect(find.text('استبدال المكان الأول'), findsOneWidget);
      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pumpAndSettle();
      expect(container.read(comparisonProvider).map((p) => p.id), ['a', 'b']);
      await tester.tap(find.text('تغيير').last);
      await tester.pumpAndSettle();
      expect(find.text('استبدال المكان الثاني'), findsOneWidget);
      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تغيير').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('select-place-c')));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(find.text('هلا فتنس'), findsWidgets);
      expect(container.read(comparisonProvider).first.id, 'a');
      tester.view.physicalSize = const Size(320, 844);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -850));
      await tester.pumpAndSettle();
      await capture(tester, 'results-small');
      expect(find.text('عرض هلا فتنس'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class DiscoveryPickerHarness extends StatelessWidget {
  const DiscoveryPickerHarness({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ComparisonPicker(onSelected: () {})),
  );
}
