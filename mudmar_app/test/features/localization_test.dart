import 'dart:convert';
import 'package:intl/date_symbol_data_local.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudmar_app/app/app.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/features/discovery/domain/opening_hours.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/profile/profile_controller.dart';
import 'package:mudmar_app/l10n/localization.dart';

import '../support/auth_fixture.dart';
import '../support/demo_venue_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting());
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('search result counts follow the requested Arabic ranges', () async {
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(ar.searchResultCount(1), 'مكان واحد يناسبك');
    expect(ar.searchResultCount(2), 'مكانين يناسبك');
    for (var count = 3; count <= 10; count++) {
      expect(
        ar.searchResultCount(count),
        '${formatNumber(count, 'ar')} أماكن تناسبك',
      );
    }
    for (final count in [11, 99, 100, 101, 102, 103, 110, 111, 1000]) {
      expect(
        ar.searchResultCount(count),
        '${formatNumber(count, 'ar')} مكاناً يناسبك',
      );
    }
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    expect(en.searchResultCount(1), '1 place for you');
    expect(en.searchResultCount(2), '2 places for you');
  });

  test('language is persisted, restored, and validated', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(localeProvider), const Locale('ar'));
    await container.read(localeProvider.notifier).setLanguage('en');
    expect(container.read(localeProvider), const Locale('en'));
    expect(await loadSavedLocale(), const Locale('en'));
    final restored = ProviderContainer(
      overrides: [
        initialLocaleProvider.overrideWithValue(await loadSavedLocale()),
      ],
    );
    addTearDown(restored.dispose);
    expect(restored.read(appLocalizationsProvider).discover, 'Discover');
    await expectLater(
      container.read(localeProvider.notifier).setLanguage('fr'),
      throwsArgumentError,
    );
    expect(await loadSavedLocale(), const Locale('en'));
    await container.read(localeProvider.notifier).setLanguage('ar');
    expect(await loadSavedLocale(), const Locale('ar'));
  });

  test('unknown saved languages fall back to Arabic', () async {
    SharedPreferences.setMockInitialValues({languagePreferenceKey: 'unknown'});
    expect(await loadSavedLocale(), const Locale('ar'));
  });

  test('English formats numbers, dates, times and plural counts', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(formatNumber(12.5, en.localeName), '12.5');
    expect(formatNumber(12.5, ar.localeName), '١٢٫٥');
    expect(formatOpeningTime(960, en), '4:00 PM');
    expect(formatOpeningTime(960, ar), '٤:٠٠ م');
    expect(en.days('1', 1), '1 day');
    expect(en.days('3', 3), '3 days');
    expect(en.reviews('1', 1), '1 review');
    expect(en.reviews('3', 3), '3 reviews');
    expect(ar.days('٣', 3), '٣ أيام');
    expect(const WeeklyHours([]).labelFor(0, en), 'Opening hours unavailable');
  });

  test(
    'catalog requests send selected language and preserve page filters',
    () async {
      final client = MockClient((request) async {
        expect(request.headers['accept-language'], 'en');
        expect(request.url.queryParameters['page'], '2');
        expect(request.url.queryParameters['search'], 'gym');
        return http.Response(
          jsonEncode({
            'data': [],
            'meta': {
              'current_page': 2,
              'last_page': 2,
              'per_page': 20,
              'total': 20,
            },
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = ApiVenueRepository(
        client: client,
        baseUrl: 'https://example.test/api/v1',
        localizations: lookupAppLocalizations(const Locale('en')),
      );
      await repository.searchPage(const VenueQuery(text: 'gym'), page: 2);
    },
  );

  testWidgets(
    'saving English switches app text and direction; Arabic restores RTL',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [
          startupLocationProvider.overrideWith((ref) async {}),
          authProvider.overrideWith(SignedInAuthController.new),
          venueRepositoryProvider.overrideWithValue(DemoVenueRepository()),
          profileProvider.overrideWith(
            (ref) async => {
              'user': {
                'name': 'Test User',
                'email': 'test@example.com',
                'phone': '',
                'email_verified_at': null,
              },
              'favorites_count': 0,
              'bookings_count': 0,
            },
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(routerProvider).go('/profile/language');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MudmarApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.text('حفظ اللغة'))),
        TextDirection.rtl,
      );
      await tester.tap(find.text('English'));
      await tester.pump();
      await tester.tap(find.text('حفظ اللغة'));
      await tester.pumpAndSettle();
      expect(container.read(localeProvider), const Locale('en'));
      expect(find.text('My account'), findsWidgets);
      expect(
        Directionality.of(tester.element(find.text('Settings'))),
        TextDirection.ltr,
      );
      expect(await loadSavedLocale(), const Locale('en'));
      container.read(routerProvider).go('/profile/language');
      await tester.pumpAndSettle();
      expect(find.text('Save language'), findsOneWidget);
      await tester.tap(find.text('العربية'));
      await tester.pump();
      await tester.tap(find.text('Save language'));
      await tester.pumpAndSettle();
      expect(container.read(localeProvider), const Locale('ar'));
      expect(
        Directionality.of(tester.element(find.text('الإعدادات'))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
