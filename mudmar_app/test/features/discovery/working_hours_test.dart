import 'package:intl/date_symbol_data_local.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/features/discovery/domain/opening_hours.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/place_widgets.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/working_hours.dart';
import 'package:mudmar_app/l10n/localization.dart';

final testL10n = lookupAppLocalizations(const Locale('ar'));

const periods = [
  OpeningPeriod(weekday: 0, opensAt: 0, closesAt: 1439),
  OpeningPeriod(weekday: 1, opensAt: 540, closesAt: 1020),
  OpeningPeriod(weekday: 2, opensAt: 960, closesAt: 1380),
  OpeningPeriod(weekday: 2, opensAt: 480, closesAt: 720),
  OpeningPeriod(weekday: 3, opensAt: 480, closesAt: 1380),
  OpeningPeriod(weekday: 4, opensAt: 480, closesAt: 1380),
  OpeningPeriod(weekday: 6, opensAt: 600, closesAt: 1320),
];
Venue place(List<OpeningPeriod> hours) => Venue(
  id: '1',
  name: 'وقت اللياقة — الياسمين',
  district: 'الياسمين',
  price: 299,
  rating: 4.8,
  distance: 1.2,
  image: '',
  openingHours: hours,
);
void main() {
  const schedule = WeeklyHours(periods);
  setUpAll(() async {
    await initializeDateFormatting();
    final loader = FontLoader('ThmanyahSans')
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Regular.otf'))
      ..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'));
    await loader.load();
  });
  test('today uses Riyadh date across UTC midnight and week boundaries', () {
    expect(WeeklyHours.today(DateTime.utc(2026, 12, 7, 20, 59)), 1);
    expect(WeeklyHours.today(DateTime.utc(2026, 12, 7, 21)), 2);
    expect(WeeklyHours.today(DateTime.utc(2026, 12, 12, 21)), 0);
  });
  test('split shifts sort and check exact opening and closing boundaries', () {
    expect(
      schedule.labelFor(2, testL10n),
      '٨:٠٠ ص – ١٢:٠٠ م\n٤:٠٠ م – ١١:٠٠ م',
    );
    expect(schedule.isOpenAt(DateTime.utc(2026, 12, 8, 5)), isTrue);
    expect(schedule.isOpenAt(DateTime.utc(2026, 12, 8, 9)), isFalse);
    expect(
      schedule.statusAt(DateTime.utc(2026, 12, 8, 10), testL10n),
      'مغلق الآن · يفتح ٤:٠٠ م',
    );
    expect(
      schedule.statusAt(DateTime.utc(2026, 12, 8, 14), testL10n),
      'مفتوح الآن · يغلق ١١:٠٠ م',
    );
    expect(schedule.isOpenAt(DateTime.utc(2026, 12, 8, 20)), isFalse);
  });
  test('closed days, unknown schedules and all-day hours stay distinct', () {
    expect(schedule.labelFor(5, testL10n), 'مغلق');
    expect(
      const WeeklyHours([]).labelFor(5, testL10n),
      'ساعات العمل غير متاحة',
    );
    expect(schedule.labelFor(0, testL10n), 'مفتوح ٢٤ ساعة');
    expect(schedule.isOpenAt(DateTime.utc(2026, 12, 6, 20, 59)), isTrue);
    expect(formatOpeningTime(0, testL10n), '١٢:٠٠ ص');
    expect(formatOpeningTime(720, testL10n), '١٢:٠٠ م');
  });
  test('API hours retain day and minute values', () {
    final period = OpeningPeriod.fromJson({
      'weekday': 2,
      'opens_at': '08:30:00',
      'closes_at': '22:45:00',
    });
    expect(period.weekday, 2);
    expect(period.opensAt, 510);
    expect(period.closesAt, 1365);
  });
  Future<ProviderContainer> launch(
    WidgetTester tester, {
    double width = 390,
    List<OpeningPeriod> hours = periods,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        openingHoursClockProvider.overrideWithValue(
          DateTime.utc(2026, 12, 8, 7),
        ),
      ],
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
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: TodayWorkingHours(place: place(hours)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('today summary opens the seven-day sheet from its clock', (
    tester,
  ) async {
    final container = await launch(tester);
    expect(find.text('ساعات العمل لليوم · الثلاثاء'), findsOneWidget);
    expect(find.text('٨:٠٠ ص – ١٢:٠٠ م\n٤:٠٠ م – ١١:٠٠ م'), findsOneWidget);
    await tester.tap(find.byType(PlaceIcon));
    await tester.pumpAndSettle();
    expect(find.text('ساعات العمل'), findsOneWidget);
    expect(find.text('اليوم'), findsOneWidget);
    expect(find.text('مفتوح الآن · يغلق ١٢:٠٠ م'), findsOneWidget);
    for (final day in WeeklyHours.days(testL10n)) {
      expect(find.text(day), findsOneWidget);
    }
    if (const bool.fromEnvironment('CAPTURE_HOURS')) {
      await tester.runAsync(() async {
        final image = await tester
            .renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('capture')),
            )
            .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '/tmp/mudmar-working-hours.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    container.updateOverrides([
      openingHoursClockProvider.overrideWithValue(
        DateTime.utc(2026, 12, 8, 21),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('ساعات العمل لليوم · الأربعاء'), findsOneWidget);
    expect(find.text('مغلق الآن · يفتح ٨:٠٠ ص'), findsOneWidget);
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.text('ساعات العمل'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('weekly sheet scrolls on narrow phones without overflow', (
    tester,
  ) async {
    await launch(tester, width: 320);
    await tester.tap(find.byType(PlaceIcon));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('جميع الأوقات بتوقيت الرياض'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'missing schedules show unavailable rather than fabricated closed days',
    (tester) async {
      await launch(tester, hours: const []);
      expect(find.text('ساعات العمل غير متاحة'), findsOneWidget);
      await tester.tap(find.byType(PlaceIcon));
      await tester.pumpAndSettle();
      expect(find.text('مغلق'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
