import 'package:mudmar_app/features/auth/push_notifications.dart';
import 'package:mudmar_app/l10n/localization.dart';
import 'package:mudmar_app/features/favorites/favorite_controller.dart';
import 'support/auth_fixture.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'dart:io';
import 'support/demo_venue_repository.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/discovery/presentation/pagination_controller.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';

void main() {
  setUpAll(() async {
    for (final family in ['ThmanyahSans', 'ThmanyahSerifDisplay']) {
      final filename = family == 'ThmanyahSans'
          ? 'thmanyahsans'
          : 'thmanyahserifdisplay';
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$filename-Regular.otf'))
        ..addFont(rootBundle.load('assets/fonts/$filename-Bold.otf'));
      await loader.load();
    }
  });
  Future<ProviderContainer> launch(
    WidgetTester tester,
    String path, {
    Size size = const Size(390, 844),
    Locale locale = const Locale('ar'),
  }) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        bookingTapsProvider.overrideWith((_) => const Stream<String>.empty()),
        pushNotificationsProvider.overrideWith((_) async {}),
        initialLocaleProvider.overrideWithValue(locale),
        authProvider.overrideWith(SignedInAuthController.new),
        authClientProvider.overrideWithValue(favoriteTestClient()),
        venueRepositoryProvider.overrideWithValue(DemoVenueRepository()),
        locationPointProvider.overrideWithValue(const GeoPoint(24.8, 46.6)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RepaintBoundary(
          key: ValueKey('capture'),
          child: MudmarApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go(path);
    if (path.contains('state=loading')) {
      await tester.pump(const Duration(milliseconds: 400));
    } else {
      await tester.pumpAndSettle();
    }
    await tester.runAsync(() async {
      final context = tester.element(find.byType(MaterialApp));
      for (final file
          in Directory('assets/design').listSync().whereType<File>().where(
            (file) => file.path.endsWith('.png'),
          )) {
        await precacheImage(AssetImage(file.path), context);
      }
    });
    if (path.contains('state=loading')) {
      await tester.pump(const Duration(milliseconds: 400));
    } else {
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(seconds: 1));
    return container;
  }

  const screens = {
    'home': '/',
    'search': '/search',
    'nearby': '/nearby',
    'categories': '/categories',
    'sort': '/sort',
    'empty': '/search?state=empty',
    'loading': '/search?state=loading',
    'error': '/search?state=error',
  };
  for (final entry in screens.entries) {
    testWidgets('${entry.key} renders Arabic without layout exceptions', (
      tester,
    ) async {
      await launch(tester, entry.value);
      expect(tester.takeException(), isNull);
      if (entry.key != 'sort') {
        final nav = find.byType(Scaffold).evaluate().first.widget as Scaffold;
        expect(nav.bottomNavigationBar, isNotNull);
        final rect = tester.getRect(
          find.byType(nav.bottomNavigationBar.runtimeType),
        );
        expect(rect.bottom, lessThanOrEqualTo(844));
        expect(rect.top, greaterThan(700));
      }

      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        TextDirection.rtl,
      );
      if (const bool.fromEnvironment('CAPTURE_SCREENS')) {
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('capture')),
          );
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('artifacts/screenshots/${entry.key}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
  for (final width in [390.0, 320.0]) {
    for (final path in [
      '/',
      '/search',
      '/search?state=empty',
      '/nearby',
      '/categories',
      '/sort',
      '/compare',
      '/ai',
    ]) {
      testWidgets('English $path uses LTR at $width', (tester) async {
        await launch(
          tester,
          path,
          locale: const Locale('en'),
          size: Size(width, 844),
        );
        expect(tester.takeException(), isNull);
        expect(
          Directionality.of(tester.element(find.byType(Scaffold).first)),
          TextDirection.ltr,
        );
        if (path == '/' &&
            width == 390 &&
            const bool.fromEnvironment('CAPTURE_SCREENS')) {
          await tester.runAsync(() async {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('capture')),
            );
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              '/tmp/mudmar-home-en.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      });
    }
  }
  testWidgets('search handles empty results and reset recovers', (
    tester,
  ) async {
    await launch(tester, '/search');
    await tester.enterText(find.byType(TextField), 'غير موجود');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('نوسّع الدائرة؟'), findsOneWidget);
    await tester.tap(find.text('تعديل التصفية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح الكل'));
    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();
    expect(find.text('نوسّع الدائرة؟'), findsNothing);
  });
  testWidgets('sort applies order', (tester) async {
    final container = await launch(tester, '/sort');
    await tester.tap(find.text('الأقل سعرًا'));
    await tester.tap(find.text('تطبيق الترتيب'));
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).sort, VenueSort.price);
    expect(
      container.read(searchFeedProvider).requireValue.items.first.price,
      249,
    );
  });
  testWidgets('closest sort applies ascending distances', (tester) async {
    final container = await launch(tester, '/sort');
    await tester.tap(find.text('الأقرب إليك'));
    await tester.tap(find.text('تطبيق الترتيب'));
    await tester.pumpAndSettle();
    expect(container.read(queryProvider).sort, VenueSort.distance);
    final distances = container
        .read(searchFeedProvider)
        .requireValue
        .items
        .map((venue) => venue.distance!)
        .toList();
    expect(distances, orderedEquals([...distances]..sort()));
  });
  testWidgets('favorite toggles shared state', (tester) async {
    final container = await launch(tester, '/search');
    await tester.tap(find.byTooltip('إضافة إلى المفضلة').first);
    await tester.pumpAndSettle();
    expect(container.read(favoriteProvider('venue-0')).value, isTrue);
    await tester.tap(find.byTooltip('إزالة من المفضلة').first);
    await tester.pumpAndSettle();
    expect(container.read(favoriteProvider('venue-0')).value, isFalse);
  });
  testWidgets('narrow phone renders', (tester) async {
    await launch(tester, '/', size: const Size(320, 700));
    expect(tester.takeException(), isNull);
  });
}
