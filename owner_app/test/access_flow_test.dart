import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'dart:async';
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/app/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'owner_context_test.dart' show identity, org, access, place;
import 'support.dart';

Future<ProviderContainer> mount(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler, {
  bool arabic = false,
  MemoryTokens? tokens,
}) async {
  SharedPreferences.setMockInitialValues({
    'owner_locale': arabic ? 'ar' : 'en',
  });
  final container = ProviderContainer(
    overrides: [
      preferencesProvider.overrideWithValue(
        await SharedPreferences.getInstance(),
      ),
      tokenStoreProvider.overrideWithValue(tokens ?? MemoryTokens('token')),
      httpClientProvider.overrideWithValue(MockClient(handler)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const OwnerApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets(
    'restricted staff sees permitted tabs; direct links are guarded',
    (tester) async {
      final calls = <String>[];
      final container = await mount(tester, (request) async {
        calls.add(request.url.path);
        if (request.url.path.endsWith('/me')) return jsonResponse(identity);
        if (request.url.path.endsWith('/access')) {
          return jsonResponse(
            access(1, permissions: ['places.view'], scope: 'specific'),
          );
        }
        if (request.url.path.endsWith('/places')) {
          return jsonResponse(envelope([place(8)]));
        }
        return jsonResponse(envelope([org(1)]));
      });
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Bookings'), findsNothing);
      container.read(routerProvider).go('/bookings');
      await tester.pumpAndSettle();
      expect(find.text('Your access has changed'), findsOneWidget);
      expect(calls.any((path) => path.endsWith('/bookings')), isFalse);
      container.read(routerProvider).go('/places');
      await tester.pumpAndSettle();
      expect(find.text('Court 8'), findsOneWidget);
    },
  );
  testWidgets(
    'organization selection is searchable and subsequent page preserves query',
    (tester) async {
      final queries = <Map<String, String>>[];
      await mount(tester, (request) async {
        if (request.url.path.endsWith('/me')) return jsonResponse(identity);
        queries.add(request.url.queryParameters);
        return jsonResponse(
          envelope(
            [org(int.parse(request.url.queryParameters['page'] ?? '1'))],
            total: 51,
            last: 3,
            page: int.parse(request.url.queryParameters['page'] ?? '1'),
          ),
        );
      });
      expect(find.text('Choose an organization'), findsOneWidget);
      expect(queries.length, 1);
      await tester.enterText(find.byType(TextField), 'sport');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(queries.last['search'], 'sport');
      expect(queries.last['page'], '2');
    },
  );
  testWidgets(
    'foreground refresh removes revoked navigation and guards existing route',
    (tester) async {
      var revoked = false;
      final container = await mount(tester, (request) async {
        if (request.url.path.endsWith('/me')) return jsonResponse(identity);
        if (request.url.path.endsWith('/access')) {
          return jsonResponse(
            access(
              1,
              permissions: revoked
                  ? ['places.view']
                  : ['places.view', 'bookings.view'],
            ),
          );
        }
        return jsonResponse(envelope([org(1)]));
      });
      container.read(routerProvider).go('/bookings');
      await tester.pumpAndSettle();
      expect(find.text('Choose a place to view its bookings.'), findsOneWidget);
      revoked = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Your access has changed'), findsOneWidget);
      expect(
        container.read(ownerContextProvider).allows('bookings.view'),
        isFalse,
      );
    },
  );
  testWidgets('empty access offers recovery and guards direct navigation', (
    tester,
  ) async {
    final container = await mount(
      tester,
      (request) async => request.url.path.endsWith('/me')
          ? jsonResponse(identity)
          : jsonResponse(envelope([], total: 0)),
    );
    expect(find.text('No organizations available'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    container.read(routerProvider).go('/places');
    await tester.pumpAndSettle();
    expect(find.text('No organizations available'), findsOneWidget);
  });
  testWidgets('Arabic shell and tablet rail render correctly', (tester) async {
    tester.view.physicalSize = const Size(1024, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, (request) async {
      if (request.url.path.endsWith('/me')) return jsonResponse(identity);
      if (request.url.path.endsWith('/access')) return jsonResponse(access(1));
      return jsonResponse(envelope([org(1)]));
    }, arabic: true);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(NavigationRail))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'inactive account gets contact guidance and can return to sign-in',
    (tester) async {
      final tokens = MemoryTokens('token');
      await mount(tester, (_) async => http.Response('', 403), tokens: tokens);
      expect(
        find.text(
          'Your account is unavailable. Contact your organization administrator.',
        ),
        findsOneWidget,
      );
      expect(tokens.value, isNull);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(Form), findsOneWidget);
    },
  );
  testWidgets(
    'login handles visibility, throttling, invalid credentials and duplicate submits',
    (tester) async {
      final pending = Completer<http.Response>();
      var status = 429;
      var calls = 0;
      final tokens = MemoryTokens();
      await mount(tester, (request) async {
        calls++;
        if (calls == 1) return pending.future;
        return http.Response('', status);
      }, tokens: tokens);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'owner@example.test');
      await tester.enterText(fields.last, 'password');
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);
      final button = find.widgetWithText(FilledButton, 'Sign in');
      await tester.tap(button);
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(calls, 1);
      pending.complete(http.Response('', 429));
      await tester.pumpAndSettle();
      expect(
        find.text('Too many attempts. Please wait and try again.'),
        findsOneWidget,
      );
      status = 422;
      await tester.enterText(fields.last, 'wrong-password');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Check your email and password.'), findsOneWidget);
      expect(tokens.value, isNull);
    },
  );
  testWidgets('shell supports narrow screens and large text', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(tester, (request) async {
      if (request.url.path.endsWith('/me')) return jsonResponse(identity);
      if (request.url.path.endsWith('/access')) return jsonResponse(access(1));
      return jsonResponse(envelope([org(1)]));
    });
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'organization switch retains permitted tab and clears selected place',
    (tester) async {
      final container = await mount(tester, (request) async {
        if (request.url.path.endsWith('/me')) return jsonResponse(identity);
        if (request.url.path.endsWith('/access')) {
          return jsonResponse(access(request.url.path.contains('/2/') ? 2 : 1));
        }
        return jsonResponse(envelope([org(1), org(2)], total: 2));
      });
      await tester.tap(find.text('Organization 1'));
      await tester.pumpAndSettle();
      container.read(routerProvider).go('/bookings');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('organization-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Organization 2'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a place to view its bookings.'), findsOneWidget);
      expect(container.read(ownerContextProvider).organization?.id, 2);
    },
  );
}
