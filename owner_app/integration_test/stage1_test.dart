import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/app/providers.dart';
import 'package:mudmar_owner/core/security/token_store.dart';
import 'package:mudmar_owner/core/network/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../test/owner_context_test.dart' show identity, org, access, place;
import '../test/support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'sign-in, scoped navigation, context switches, revocation and logout',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      final previousLocale = preferences.getString('owner_locale');
      final contextKey =
          'owner_context_${Uri.encodeComponent('https://owner-stage1.invalid/api/v1/')}_1';
      await preferences.remove(contextKey);
      await preferences.setString('owner_locale', 'en');
      final tokens = SecureTokenStore(
        const FlutterSecureStorage(),
        namespace: 'stage1_integration_only',
      );
      await tokens.clear();
      var revoked = false;
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/login')) {
          return jsonResponse({'user': identity, 'token': 'stage1-test-token'});
        }
        if (path.endsWith('/logout')) return http.Response('', 204);
        if (path.endsWith('/me')) return jsonResponse(identity);
        if (path.endsWith('/organizations')) {
          return jsonResponse(envelope([org(1), org(2)], total: 2));
        }
        if (path.endsWith('/access')) {
          return jsonResponse(
            access(
              path.contains('/2/') ? 2 : 1,
              permissions: revoked
                  ? ['places.view']
                  : ['places.view', 'bookings.view'],
            ),
          );
        }
        if (path.endsWith('/places')) return jsonResponse(envelope([place(8)]));
        if (path.endsWith('/places/8')) return jsonResponse(place(8));
        if (path.endsWith('/bookings')) {
          return jsonResponse(
            envelope([
              {
                'id': 7,
                'place_id': 8,
                'reference': 'scope-one-booking',
                'type': 'slot',
                'status': 'confirmed',
                'total_riyal': 120,
                'created_at': '2026-12-16T08:00:00Z',
              },
            ]),
          );
        }
        return http.Response('', 404);
      });
      final container = ProviderContainer(
        overrides: [
          preferencesProvider.overrideWithValue(preferences),
          apiConfigProvider.overrideWithValue(
            ApiConfig(
              environment: AppEnvironment.staging,
              baseUrl: 'https://owner-stage1.invalid/api/v1',
            ),
          ),
          tokenStoreProvider.overrideWithValue(tokens),
          httpClientProvider.overrideWithValue(client),
        ],
      );
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const OwnerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).first,
          'owner@example.test',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'test-password',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
        await tester.pumpAndSettle();
        expect(find.text('Choose an organization'), findsOneWidget);
        await tester.tap(find.text('Organization 1'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Bookings'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('place-switch')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Court 8'));
        await tester.pumpAndSettle();
        // Native secure-storage and access refresh can finish after the first
        // idle frame. Wait for the authenticated result, not just animations.
        for (
          var attempt = 0;
          attempt < 100 &&
              find.textContaining('scope-one-booking').evaluate().isEmpty;
          attempt++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.textContaining('scope-one-booking'), findsOneWidget);
        await tester.tap(find.byKey(const Key('organization-switch')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Organization 2'));
        await tester.pumpAndSettle();
        expect(find.textContaining('scope-one-booking'), findsNothing);
        expect(
          find.text('Choose a place to view its bookings.'),
          findsOneWidget,
        );
        revoked = true;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.text('Your access has changed'), findsOneWidget);
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('More'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(find.byType(Form), findsOneWidget);
        expect(await tokens.read(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        client.close();
        await tokens.clear();
        await preferences.remove(contextKey);
        if (previousLocale == null) {
          await preferences.remove('owner_locale');
        } else {
          await preferences.setString('owner_locale', previousLocale);
        }
      }
    },
  );
}
