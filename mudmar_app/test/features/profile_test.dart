import 'dart:async';
import 'package:mudmar_app/core/design/shimmer.dart';
import 'package:mudmar_app/l10n/localization.dart';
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
import '../support/auth_fixture.dart';

void main() {
  setUpAll(() async {
    final fonts = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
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
    Locale locale = const Locale('ar'),
    bool fail = false,
    Completer<void>? loading,
  }) async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('Home')),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const ProfileScreen(),
          routes: [...profileSettingsRoutes],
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
                if (loading != null) await loading.future;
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
              if (request.url.path.endsWith('/profile/email')) {
                return http.Response(
                  jsonEncode({
                    'email': jsonDecode(request.body)['email'],
                    'resend_after': 30,
                  }),
                  200,
                  headers: {'content-type': 'application/json; charset=utf-8'},
                );
              }
              if (request.url.path.endsWith('/profile/email/verify')) {
                if (jsonDecode(request.body)['code'] != '123456') {
                  return http.Response('{"message":"Invalid code"}', 422);
                }
                return http.Response(
                  jsonEncode({...user, 'email': 'new@example.com'}),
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
              if (request.url.path.endsWith('/logout') ||
                  request.url.path.endsWith('/password')) {
                return http.Response('', 204);
              }
              return http.Response(
                jsonEncode(user),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }),
          ),
        ],
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp.router(
            theme: AppTheme.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      ),
    );
    if (loading == null) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }
  }

  testWidgets('only confirming the sign-out sheet logs out and returns home', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await launch(tester, '/profile', requests, size: const Size(320, 640));
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    Future<void> openSheet() async {
      final row = find.text('تسجيل الخروج');
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        find.text('هل أنت متأكد من رغبتك في تسجيل الخروج؟'),
        findsOneWidget,
      );
    }

    final logouts = requests.where((r) => r.url.path.endsWith('/logout'));
    await openSheet();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    await openSheet();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(IconButton),
      ),
    );
    await tester.pumpAndSettle();
    await openSheet();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(logouts, isEmpty);

    await openSheet();
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(logouts, hasLength(1));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('English profile centers the avatar and opens the editor', (
    tester,
  ) async {
    await launch(
      tester,
      '/profile',
      [],
      locale: const Locale('en'),
      size: const Size(320, 640),
    );
    final edit = find.text('Edit');
    final card = find.ancestor(of: edit, matching: find.byType(InkWell)).first;
    expect(tester.getSize(card).height, 122);
    expect(
      tester.getCenter(find.text('أ\u200Aع')).dy,
      tester.getCenter(card).dy,
    );
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  for (final locale in ['ar', 'en']) {
    testWidgets(
      'pastel shortcuts show localized counts and forward chevrons in $locale',
      (tester) async {
        await launch(tester, '/profile', [], locale: Locale(locale));
        final rtl = locale == 'ar';
        final arrows = find.byIcon(Icons.chevron_right_rounded);
        expect(arrows, findsNWidgets(2));
        expect(Icons.chevron_right_rounded.matchTextDirection, isTrue);
        expect(
          Directionality.of(tester.element(arrows.first)),
          rtl ? TextDirection.rtl : TextDirection.ltr,
        );
        final favorites = find.text(rtl ? '٢' : '2');
        expect(favorites, findsOneWidget);
        expect(find.text(rtl ? '١' : '1'), findsOneWidget);
        expect(
          tester.getCenter(arrows.first).dx < tester.getCenter(favorites).dx,
          rtl,
        );
        expect(find.byIcon(Icons.event_available_outlined), findsNWidgets(2));
      },
    );
  }

  testWidgets('profile shimmer reserves the account card on a small phone', (
    tester,
  ) async {
    final loading = Completer<void>();
    await launch(
      tester,
      '/profile',
      [],
      size: const Size(320, 640),
      loading: loading,
    );
    expect(find.byType(Shimmer), findsOneWidget);
    final avatar = find.byWidgetPredicate(
      (w) => w is SkeletonBlock && w.width == 60,
    );
    final position = tester.getTopRight(avatar);
    loading.complete();
    await tester.pumpAndSettle();
    expect(find.byType(Shimmer), findsNothing);
    expect(
      tester.getTopRight(
        find
            .byWidgetPredicate(
              (w) => w is SizedBox && w.width == 60 && w.height == 60,
            )
            .first,
      ),
      position,
    );
  });

  testWidgets(
    'edit profile opens from the account card and keeps invalid input in the sheet',
    (tester) async {
      final requests = <http.Request>[];
      await launch(tester, '/profile', requests, size: const Size(320, 640));
      await tester.tap(find.text('تعديل'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final save = find.text('حفظ التغييرات');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        tester
            .state<FormFieldState<String>>(find.byType(TextFormField).first)
            .hasError,
        isTrue,
      );
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(requests.where((request) => request.method == 'PATCH'), isEmpty);
    },
  );

  testWidgets(
    'password sheet scrolls above the keyboard and closes to profile',
    (tester) async {
      await launch(tester, '/profile', [], size: const Size(320, 640));
      final security = find.byType(ProfileRow).at(2);
      await tester.ensureVisible(security);
      await tester.pumpAndSettle();
      await tester.tap(security);
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final save = find.text('حفظ كلمة المرور');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(IconButton).last);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      await tester.drag(find.byType(ListView), const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.text(user['name']), findsOneWidget);
    },
  );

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
      if (section.isNotEmpty) {
        expect(find.byType(BottomSheet), findsOneWidget);
      }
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
      await tester.enterText(find.byType(TextFormField).at(1), 'NewPass1');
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
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('0512345678'), findsWidgets);
    expect(find.text('+966512345678'), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    await tester.ensureVisible(find.text('حفظ التغييرات'));
    await tester.tap(find.text('حفظ التغييرات'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    final saved = requests.singleWhere((r) => r.method == 'PATCH');
    expect(jsonDecode(saved.body), {'name': 'سارة محمد'});
    expect(find.text('تم حفظ التغييرات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'email is changed only after OTP and incorrect codes remain retryable',
    (tester) async {
      final requests = <http.Request>[];
      await launch(
        tester,
        '/profile/personal',
        requests,
        size: const Size(320, 640),
      );
      final emailRow = find.widgetWithText(ProfileRow, 'البريد الإلكتروني');
      await tester.ensureVisible(emailRow);
      await tester.tap(emailRow);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).last,
        'new@example.com',
      );
      await tester.ensureVisible(find.text('إرسال الرمز'));
      await tester.tap(find.text('إرسال الرمز'));
      await tester.pumpAndSettle();
      expect(
        requests.where((r) => r.url.path.endsWith('/profile/email/verify')),
        isEmpty,
      );
      expect(requests.last.body, jsonEncode({'email': 'new@example.com'}));
      await tester.enterText(find.byType(TextFormField).last, '000000');
      await tester.ensureVisible(find.text('تأكيد البريد الإلكتروني'));
      await tester.tap(find.text('تأكيد البريد الإلكتروني'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid code'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last, '123456');
      await tester.tap(find.text('تأكيد البريد الإلكتروني'));
      await tester.pumpAndSettle();
      expect(
        requests
            .lastWhere((r) => r.url.path.endsWith('/profile/email/verify'))
            .body,
        jsonEncode({'code': '123456'}),
      );
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('تم حفظ التغييرات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'successful password change clears the session and prompts sign in',
    (tester) async {
      final requests = <http.Request>[];
      await launch(tester, '/profile/security', requests);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'OldPassword123',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'NewPass1');
      await tester.enterText(find.byType(TextFormField).at(2), 'NewPass1');
      await tester.ensureVisible(find.text('حفظ كلمة المرور'));
      await tester.tap(find.text('حفظ كلمة المرور'));
      await tester.pumpAndSettle();
      expect(requests.where((r) => r.method == 'PUT').length, 1);
      expect(find.text('سجّل الدخول للوصول إلى حسابك'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
