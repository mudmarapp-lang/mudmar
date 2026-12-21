import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/l10n/app_localizations_ar.dart';
import 'package:mudmar_app/l10n/app_localizations_en.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/auth/push_notifications.dart';
import 'package:mudmar_app/l10n/localization.dart';
import '../../test/support/auth_fixture.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'dart:io';
import '../../test/support/demo_venue_repository.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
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
        authProvider.overrideWith(() => StoreAccount(locale.languageCode)),
        authClientProvider.overrideWithValue(favoriteTestClient()),
        venueRepositoryProvider.overrideWithValue(
          StoreVenues(locale.languageCode),
        ),
        locationPointProvider.overrideWithValue(const GeoPoint(24.8, 46.6)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: ValueKey('capture'),
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              _StoreDelegate(),
              ...AppLocalizations.localizationsDelegates,
            ],
            routerConfig: container.read(routerProvider),
          ),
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

  for (final lang in ['ar', 'en']) {
    for (final path in ['/', '/search', '/nearby', '/categories', '/ai']) {
      testWidgets('$lang $path', (tester) async {
        await launch(tester, path, locale: Locale(lang));
        await tester.runAsync(() async {
          final b = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('capture')),
          );
          for (final scale in [0.65, 2.2]) {
            final img = await b.toImage(pixelRatio: scale);
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '/tmp/mudmar-$lang-${path == '/' ? 'home' : path.substring(1)}-$scale.png',
            ).writeAsBytes(data!.buffer.asUint8List());
          }
        });
      });
    }
  }
}

class StoreVenues extends DemoVenueRepository {
  StoreVenues(this.language);
  final String language;

  @override
  Future<List<VenueCategory>> categories() async => language == 'ar'
      ? super.categories()
      : const [
          VenueCategory(id: '1', name: 'Gyms', slug: 'gym'),
          VenueCategory(id: '2', name: 'Padel courts', slug: 'padel'),
        ];

  @override
  Future<List<Venue>> search(VenueQuery query) async {
    final ar = language == 'ar';
    const names = [
      ('نادي مضمار', 'Mudmar Club'),
      ('مركز مضمار', 'Mudmar Center'),
      ('ملعب مضمار', 'Mudmar Court'),
      ('صالة مضمار', 'Mudmar Gym'),
      ('أكاديمية مضمار', 'Mudmar Academy'),
    ];
    return [
      for (final v in await super.search(query))
        Venue(
          id: v.id,
          name: ar
              ? names[v.visitCount % names.length].$1
              : names[v.visitCount % names.length].$2,
          district: v.visitCount.isEven
              ? (ar ? 'حي الربيع' : 'Spring District')
              : (ar ? 'حي النخيل' : 'Palm District'),
          city: ar ? 'الرياض' : 'Riyadh',
          price: const [99, 129, 149, 79, 179][v.visitCount % 5],
          rating: v.rating,
          reviewCount: 24 + v.visitCount,
          distance: v.distance,
          image: v.image,
          visitCount: v.visitCount,
          isRecommended: v.isRecommended,
        ),
    ];
  }
}

class _StoreArabic extends AppLocalizationsAr {
  @override
  String get gymNearbyForAround => 'نادي قريب مني بحدود ١٥٠ ريال';
}

class _StoreEnglish extends AppLocalizationsEn {
  @override
  String get gymNearbyForAround => 'A gym near me for around SAR 150';
}

class _StoreDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _StoreDelegate();
  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);
  @override
  Future<AppLocalizations> load(Locale locale) async =>
      locale.languageCode == 'ar' ? _StoreArabic() : _StoreEnglish();
  @override
  bool shouldReload(_StoreDelegate old) => false;
}

class StoreAccount extends AuthController {
  StoreAccount(this.language);
  final String language;
  @override
  Future<AuthSession?> build() async => AuthSession(
    'test-token',
    language == 'ar' ? 'أحمد' : 'Ahmed',
    'customer@example.com',
  );
}
