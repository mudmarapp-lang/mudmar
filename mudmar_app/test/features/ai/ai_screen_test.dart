import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/ai/ai_assistant.dart';
import 'package:mudmar_app/features/ai/ai_screen.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import '../../support/demo_venue_repository.dart';

class SignedIn extends AuthController {
  @override
  Future<AuthSession?> build() async =>
      const AuthSession('token', 'Test', 'test@test.com');
}

class FakeAssistant extends AiAssistant {
  FakeAssistant(super.ref);
  bool fail = false;
  final sent = <Map<String, dynamic>>[];
  @override
  Future<AiReply> send(String message, Map<String, dynamic> preferences) async {
    sent.add(Map.of(preferences));
    if (fail) {
      fail = false;
      throw Exception('offline');
    }
    return AiReply('أبحث لك الآن', true, {
      'search': 'الياسمين',
      'max_price': 300,
      'duration_days': 30,
      'amenities': ['pool'],
      'sort': 'price',
      'use_location': false,
    });
  }
}

class PagedCatalog extends DemoVenueRepository {
  final calls = <({int page, VenueQuery query})>[];
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) async {
    calls.add((page: page, query: query));
    return VenuePage(
      items: DemoVenueRepository.venues.skip((page - 1) * 5).take(5).toList(),
      total: 10,
      nextPage: page == 1 ? 2 : null,
    );
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('ThmanyahSans')
          ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
          ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf')))
        .load();
  });
  Future<({FakeAssistant ai, PagedCatalog catalog})> mount(
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    late FakeAssistant ai;
    final catalog = PagedCatalog();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(SignedIn.new),
          aiAssistantProvider.overrideWith((ref) => ai = FakeAssistant(ref)),
          venueRepositoryProvider.overrideWithValue(catalog),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const RepaintBoundary(
            key: ValueKey('screen'),
            child: AiScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Instantiate without issuing a request.
    final context = tester.element(find.byType(AiScreen));
    ProviderScope.containerOf(context).read(aiAssistantProvider);
    return (ai: ai, catalog: catalog);
  }

  testWidgets('starter fits RTL and keeps composer visible with keyboard', (
    tester,
  ) async {
    final state = await mount(tester);
    expect(state.catalog.calls, isEmpty);
    expect(find.text('خلّنا نلقى مكانك المناسب'), findsOneWidget);
    if (Platform.environment['AI_SCREENSHOT'] case final path?) {
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('screen')),
        );
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(find.byTooltip('إرسال الرسالة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'search pages on user scroll and preserves filters on refinement',
    (tester) async {
      final state = await mount(tester);
      await tester.tap(find.text('نادي بالياسمين بحدود ٣٠٠ ريال شهريًا'));
      await tester.pumpAndSettle();
      expect(state.catalog.calls.map((c) => c.page), [1]);
      for (var i = 0; i < 9 && state.catalog.calls.length == 1; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -650));
        await tester.pumpAndSettle();
      }
      expect(state.catalog.calls.map((c) => c.page), [1, 2]);
      expect(state.catalog.calls.last.query.text, 'الياسمين');
      expect(state.catalog.calls.last.query.filters.amenities, {'pool'});
      await tester.enterText(find.byType(TextField), 'أرخص');
      await tester.tap(find.byTooltip('إرسال الرسالة'));
      await tester.pumpAndSettle();
      expect(state.ai.sent.last['max_price'], 300);
      expect(state.ai.sent.last['duration_days'], 30);
      expect(state.catalog.calls.last.page, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed request retries without duplicating user message', (
    tester,
  ) async {
    final state = await mount(tester);
    state.ai.fail = true;
    await tester.enterText(find.byType(TextField), 'أبغى نادي');
    await tester.tap(find.byTooltip('إرسال الرسالة'));
    await tester.pumpAndSettle();
    expect(find.text('أبغى نادي'), findsOneWidget);
    await tester.ensureVisible(find.text('إعادة المحاولة'));
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('أبغى نادي'), findsOneWidget);
    expect(state.ai.sent.length, 2);
    expect(state.catalog.calls.length, 1);
  });
}
