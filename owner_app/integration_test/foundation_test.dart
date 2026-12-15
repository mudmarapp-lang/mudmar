import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/app/providers.dart';
import 'package:mudmar_owner/core/security/token_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('native secure storage round trip and bilingual startup', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    // Use a dedicated test namespace; never overwrite a real owner session.
    final container = ProviderContainer();
    final realStore = container.read(tokenStoreProvider) as SecureTokenStore;
    final tokens = SecureTokenStore(
      realStore.storage,
      namespace: 'integration_test_only',
    );
    try {
      await tokens.clear();
      await tokens.write('integration-test-value');
      expect(await tokens.read(), 'integration-test-value');
      await tokens.clear();
      await preferences.setString('owner_locale', 'ar');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(preferences),
            tokenStoreProvider.overrideWithValue(tokens),
          ],
          child: const OwnerApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('منشآتك في مكان واحد'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Your venues, together'), findsOneWidget);
      expect(find.byType(Form), findsOneWidget);
    } finally {
      await tokens.clear();
      container.dispose();
    }
  });
}
