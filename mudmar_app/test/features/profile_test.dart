import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/profile/profile_screens.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../support/auth_fixture.dart';

void main() {
  setUpAll(() async {
    final fonts = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await fonts.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final user = <String, dynamic>{
    'name': 'أحمد العتيبي',
    'email': 'name@example.com',
    'phone': '+966512345678',
    'email_verified_at': '2026-01-01',
    'email_notifications': true,
    'app_notifications': true,
  };
  Future<void> launch(
    WidgetTester tester,
    String path,
    List<http.Request> requests, {
    Size size = const Size(390, 844),
    bool fail = false,
  }) async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const ProfileScreen(),
          routes: [
            for (final section in [
              'personal',
              'security',
              'notifications',
              'language',
            ])
              GoRoute(
                path: section,
                builder: (_, _) => ProfileScreen(section: section),
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authProvider.overrideWith(SignedInAuthController.new),
          authClientProvider.overrideWithValue(
            MockClient((request) async {
              requests.add(request);
              expect(request.headers['authorization'], 'Bearer test-token');
              if (request.method == 'GET') {
                return http.Response(
                  jsonEncode({
                    'user': user,
                    'favorites_count': 2,
                    'bookings_count': 1,
                  }),
                  200,
                  headers: {'content-type': 'application/json; charset=utf-8'},
                );
              }
              if (fail) {
                return http.Response(
                  '{"message":"تعذر الحفظ"}',
                  500,
                  headers: {'content-type': 'application/json; charset=utf-8'},
                );
              }
              return http.Response(
                request.url.path.endsWith('password') ? '' : jsonEncode(user),
                request.url.path.endsWith('password') ? 204 : 200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }),
          ),
        ],
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp.router(
            theme: AppTheme.light,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final section in [
    '',
    'personal',
    'security',
    'notifications',
    'language',
  ]) {
    testWidgets('profile $section renders without overflow at phone widths', (
      tester,
    ) async {
      await launch(tester, '/profile${section.isEmpty ? '' : '/$section'}', []);
      expect(tester.takeException(), isNull);
      if (Platform.environment['CAPTURE_PROFILE'] == '1') {
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('capture')),
          );
          final shot = await boundary.toImage();
          final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '/tmp/profile_${section.isEmpty ? 'overview' : section}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          shot.dispose();
        });
      }
      await launch(
        tester,
        '/profile${section.isEmpty ? '' : '/$section'}',
        [],
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'notification changes are sent to the API and failures remain retryable',
    (tester) async {
      final requests = <http.Request>[];
      await launch(tester, '/profile/notifications', requests, fail: true);
      await tester.tap(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is Semantics && widget.properties.toggled != null,
            )
            .first,
      );
      await tester.tap(find.text('حفظ التفضيلات'));
      await tester.pumpAndSettle();
      final body = jsonDecode(requests.last.body) as Map;
      expect(body['email_notifications'], false);
      expect(body['app_notifications'], true);
      expect(find.text('تعذر الحفظ'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
    },
  );
  testWidgets(
    'password validation prevents mismatched confirmation from being sent',
    (tester) async {
      final requests = <http.Request>[];
      await launch(tester, '/profile/security', requests);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'OldPassword123',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'NewPassword123',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'Mismatch');
      await tester.ensureVisible(find.text('حفظ كلمة المرور'));
      await tester.tap(find.text('حفظ كلمة المرور'));
      await tester.pumpAndSettle();
      expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
      expect(requests.where((r) => r.method == 'PUT'), isEmpty);
    },
  );
  testWidgets('personal details save to the authenticated API', (tester) async {
    final requests = <http.Request>[];
    await launch(tester, '/profile/personal', requests);
    await tester.enterText(find.byType(TextFormField).at(0), 'سارة');
    await tester.enterText(find.byType(TextFormField).at(1), 'محمد');
    await tester.enterText(find.byType(TextFormField).at(2), '+966511111111');
    await tester.ensureVisible(find.text('حفظ التغييرات'));
    await tester.tap(find.text('حفظ التغييرات'));
    await tester.pumpAndSettle();
    final saved = requests.singleWhere((r) => r.method == 'PATCH');
    expect(jsonDecode(saved.body), {
      'name': 'سارة محمد',
      'phone': '+966511111111',
    });
    expect(find.text('تم حفظ التغييرات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'successful password change clears the session and prompts sign in',
    (tester) async {
      final requests = <http.Request>[];
      await launch(tester, '/profile/security', requests);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'OldPassword123',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'NewPassword123',
      );
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'NewPassword123',
      );
      await tester.ensureVisible(find.text('حفظ كلمة المرور'));
      await tester.tap(find.text('حفظ كلمة المرور'));
      await tester.pumpAndSettle();
      expect(requests.where((r) => r.method == 'PUT').length, 1);
      expect(find.text('سجّل الدخول للوصول إلى حسابك'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
