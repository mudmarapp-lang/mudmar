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
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/reviews/review_screens.dart';
import '../../support/auth_fixture.dart';
import 'package:mudmar_app/l10n/localization.dart';

final testL10n = lookupAppLocalizations(const Locale('ar'));

http.Response response(String body, int code) => http.Response(
  body,
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  setUpAll(() async {
    final loader = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await loader.load();
  });
  Future<void> launch(
    WidgetTester tester,
    Widget screen,
    http.Client client, {
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 20);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => screen)],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(SignedInAuthController.new),
          authClientProvider.overrideWithValue(client),
        ],
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('REVIEW_CAPTURES')) return;
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('/tmp/mudmar-reviews')..createSync(recursive: true);
      File(
        '${dir.path}/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Map<String, dynamic> row(int id) => {
    'id': id,
    'name': 'أحمد العتيبي',
    'rating': 5,
    'title': 'تجربة تستحق التكرار',
    'comment': 'المرافق نظيفة، الأجهزة متنوعة، والطاقم متعاون. أنصح بتجربته.',
    'visit_date': '2026-11-25',
    'visit_type': 'individual',
    'reply': 'شكرًا أحمد، سعداء بتجربتك معنا.',
  };
  Map<String, dynamic> page({bool empty = false, int number = 1}) => {
    'data': empty ? [] : [row(number * 2 - 1), row(number * 2)],
    'total': empty ? 0 : 4,
    'current_page': number,
    'next_page_url': !empty && number == 1 ? 'next' : null,
    'summary': {
      'name': 'وقت اللياقة — الياسمين',
      'rating': empty ? null : 4.8,
      'count': empty ? 0 : 128,
      'distribution': empty
          ? <String, int>{}
          : {'5': 88, '4': 28, '3': 8, '2': 3, '1': 1},
    },
  };

  testWidgets(
    'reviews request subsequent pages only after scrolling and retain place scope',
    (tester) async {
      final requested = <Uri>[];
      await launch(
        tester,
        const ReviewsScreen(placeId: '17'),
        MockClient((request) async {
          requested.add(request.url);
          return response(
            jsonEncode(
              page(number: int.parse(request.url.queryParameters['page']!)),
            ),
            200,
          );
        }),
      );
      expect(requested, hasLength(1));
      expect(find.text('تقييمات المكان'), findsOneWidget);
      expect(find.text('رد المكان'), findsWidgets);
      await capture(tester, 'reviews');
      await tester.drag(find.byType(ListView), const Offset(0, -650));
      await tester.pumpAndSettle();
      expect(requested, hasLength(2));
      expect(requested.last.path, endsWith('/places/17/reviews'));
      expect(requested.last.queryParameters, {'page': '2', 'per_page': '10'});
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'empty and failed review requests show distinct actionable states',
    (tester) async {
      var fail = true;
      await launch(
        tester,
        const ReviewsScreen(placeId: '17'),
        MockClient(
          (_) async => fail
              ? response('{}', 500)
              : response(jsonEncode(page(empty: true)), 200),
        ),
      );
      expect(find.text('تعذر تحميل التقييمات'), findsOneWidget);
      expect(find.text('اكتب أول تقييم'), findsNothing);
      fail = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('كن أول من يشارك تجربته'), findsOneWidget);
      await capture(tester, 'empty');
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [390.0, 320.0]) {
    testWidgets(
      'rating form validates every category, binds booking, submits once and confirms at $width',
      (tester) async {
        final submitted = <http.Request>[];
        await launch(
          tester,
          const WriteReviewScreen(
            placeId: '17',
            placeName: 'وقت اللياقة — الياسمين',
          ),
          MockClient((request) async {
            if (request.method == 'POST') {
              submitted.add(request);
              return response('{"id":1,"status":"pending"}', 201);
            }
            return response(
              jsonEncode({
                'data': [
                  {'id': 42, 'created_at': '2026-01-01T12:00:00+03:00'},
                ],
                'total': 1,
                'next_page_url': null,
              }),
              200,
            );
          }),
          width: width,
        );
        await tester.tap(find.textContaining('حجز #'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'تجربة تستحق التكرار',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'المرافق نظيفة والطاقم متعاون.',
        );
        await tester.tap(find.text('إرسال التقييم'));
        await tester.pumpAndSettle();
        expect(find.text('اختر تقييمًا لكل فئة.'), findsOneWidget);
        expect(submitted, isEmpty);
        for (final label in ratingLabels(testL10n).values) {
          await tester.ensureVisible(find.bySemanticsLabel('$label: 4 من 5'));
          await tester.tap(find.bySemanticsLabel('$label: 4 من 5'));
        }
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 5));
        if (width == 390) {
          await tester.drag(find.byType(ListView), const Offset(0, 1000));
          await tester.pumpAndSettle();
          await capture(tester, 'write');
        }
        await tester.tap(find.text('إرسال التقييم'));
        await tester.pumpAndSettle();
        expect(submitted, hasLength(1));
        expect(submitted.single.url.path, endsWith('/bookings/42/review'));
        expect(submitted.single.headers['Authorization'], 'Bearer test-token');
        final body = jsonDecode(submitted.single.body) as Map<String, dynamic>;
        expect(body['ratings'], {
          for (final key in ratingLabels(testL10n).keys) key: 4,
        });
        expect(body['visit_type'], 'individual');
        expect(find.text('وصلنا تقييمك'), findsOneWidget);
        if (width == 390) await capture(tester, 'success');
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('reports persist the selected reason and optional details', (
    tester,
  ) async {
    Map<String, dynamic>? submitted;
    await launch(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.paper,
                builder: (_) => const ReportReviewSheet(id: '7'),
              ),
              child: const Text('فتح البلاغ'),
            ),
          ),
        ),
      ),
      MockClient((request) async {
        submitted = jsonDecode(request.body) as Map<String, dynamic>;
        return response('{}', 201);
      }),
    );
    await tester.tap(find.text('فتح البلاغ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معلومات مضللة'));
    await tester.enterText(find.byType(TextFormField), 'تجربة غير حقيقية');
    await tester.pumpAndSettle();
    await capture(tester, 'report');
    await tester.tap(find.text('إرسال البلاغ'));
    await tester.pumpAndSettle();
    expect(submitted, {'reason': 'misleading', 'details': 'تجربة غير حقيقية'});
    expect(find.text('الإبلاغ عن تقييم'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
