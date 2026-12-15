import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/app/providers.dart';
import 'package:mudmar_owner/core/network/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support.dart';

void main() {
  testWidgets(
    'boots Arabic RTL, changes to English LTR, and validates sign-in locally',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(preferences),
            tokenStoreProvider.overrideWithValue(MemoryTokens()),
            apiConfigProvider.overrideWithValue(
              ApiConfig(
                environment: AppEnvironment.development,
                baseUrl: 'http://localhost/api/v1',
              ),
            ),
          ],
          child: const OwnerApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('منشآتك في مكان واحد'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Form))),
        TextDirection.rtl,
      );
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Your venues, together'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Form))),
        TextDirection.ltr,
      );
      expect(preferences.getString('owner_locale'), 'en');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required.'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'sign-in supports large text and a narrow phone without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({'owner_locale': 'en'});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(
              await SharedPreferences.getInstance(),
            ),
            tokenStoreProvider.overrideWithValue(MemoryTokens()),
          ],
          child: const OwnerApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
