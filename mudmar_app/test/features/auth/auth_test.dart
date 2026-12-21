import 'package:mudmar_app/l10n/localization.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/auth/auth_sheet.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await loader.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ProviderContainer> launch(
    WidgetTester tester, {
    required MockClient client,
    required VoidCallback onAction,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [authClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => requireAuth(context, onAction),
                    child: const Text('Protected'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Protected'));
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> capture(WidgetTester tester, String name) async {
    await tester.runAsync(() async {
      final context = tester.element(find.byType(AuthSheet));
      await precacheImage(
        const AssetImage('assets/design/auth_welcome.png'),
        context,
      );
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '/tmp/mudmar-auth-$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets('guest cancellation never runs protected action', (tester) async {
    var calls = 0;
    await launch(
      tester,
      client: MockClient((_) async => http.Response('{}', 500)),
      onAction: () => calls++,
    );
    expect(find.text('خلّ اختياراتك معك'), findsOneWidget);
    await capture(tester, 'guest');
    await tester.tap(find.text('أكمل التصفح كضيف'));
    await tester.pumpAndSettle();
    expect(calls, 0);
  });

  testWidgets('guest photos swap positions and respect reduced motion', (
    tester,
  ) async {
    await launch(
      tester,
      client: MockClient((_) async => http.Response('{}', 500)),
      onAction: () {},
    );
    final photo = find.image(
      const AssetImage('assets/design/auth_welcome.png'),
    );
    final start = tester.getCenter(photo);
    final button = find.text('تسجيل الدخول');
    final target = tester.getCenter(button);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 375));
    expect(photo, findsNWidgets(2));
    expect(tester.getCenter(button), target);
    await tester.pumpAndSettle();
    final end = tester.getCenter(photo);
    expect(end.dx, lessThan(start.dx));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(tester.getCenter(photo), end);
    await tester.tap(button);
    await tester.pumpAndSettle();
  });

  testWidgets('login resumes action once and persists session', (tester) async {
    var calls = 0;
    final container = await launch(
      tester,
      client: MockClient((request) async {
        if (request.url.path.endsWith('/login')) {
          expect(jsonDecode(request.body), {'phone': '512345678'});
          return http.Response(
            jsonEncode({
              'verification_required': true,
              'challenge': 'challenge',
              'phone': '0512345678',
              'resend_after': 30,
            }),
            200,
          );
        }
        expect(request.url.path, endsWith('/verify-phone'));
        expect(jsonDecode(request.body)['code'], '111111');
        return http.Response(
          jsonEncode({
            'token': 'signed-token',
            'user': {'name': 'أحمد', 'email': null, 'phone': '0512345678'},
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
      onAction: () => calls++,
    );
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    await capture(tester, 'login');
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('05xxxxxxxx'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '512345678');
    await tester.tap(find.widgetWithText(FilledButton, 'إرسال الرمز'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.enterText(find.byType(TextFormField), '111111');
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد وتسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(container.read(authProvider).value?.token, 'signed-token');
    expect(
      (await SharedPreferences.getInstance()).getString('customer_auth_token'),
      'signed-token',
    );
    await tester.tap(find.text('Protected'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(AuthSheet), findsNothing);
  });

  testWidgets(
    'registration waits for verification and accepts pasted six digit code',
    (tester) async {
      var calls = 0;
      await launch(
        tester,
        client: MockClient((request) async {
          final body = jsonDecode(request.body);
          if (request.url.path.endsWith('/register')) {
            expect(body, {'name': 'أحمد العتيبي', 'phone': '0512345678'});
            return http.Response(
              jsonEncode({
                'verification_required': true,
                'challenge': 'challenge',
                'phone': '0512345678',
                'resend_after': 30,
              }),
              201,
            );
          }
          expect(body['code'], '111111');
          return http.Response(
            jsonEncode({
              'token': 'verified-token',
              'user': {'name': 'أحمد', 'email': null, 'phone': '0512345678'},
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        onAction: () => calls++,
      );
      await tester.tap(find.text('إنشاء حساب جديد'));
      await tester.pumpAndSettle();
      await capture(tester, 'register');
      for (final (index, value) in ['أحمد العتيبي', '0512345678'].indexed) {
        await tester.enterText(find.byType(TextFormField).at(index), value);
      }
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'إنشاء الحساب'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'إنشاء الحساب'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(find.text('تحقّق من رقم جوالك'), findsOneWidget);
      await capture(tester, 'verify');
      await tester.enterText(find.byType(TextFormField), '111111');
      await tester.tap(
        find.widgetWithText(FilledButton, 'تأكيد وتسجيل الدخول'),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('narrow registration scrolls above keyboard without overflow', (
    tester,
  ) async {
    await launch(
      tester,
      client: MockClient((_) async => http.Response('{}', 500)),
      onAction: () {},
      size: const Size(320, 700),
    );
    await tester.tap(find.text('إنشاء حساب جديد'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'إنشاء الحساب'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'إنشاء الحساب'));
    await tester.pumpAndSettle();
    expect(find.text('هذا الحقل مطلوب'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
