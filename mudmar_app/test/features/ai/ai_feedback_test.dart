import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/design/app_theme.dart';
import 'package:mudmar_app/l10n/localization.dart';
import 'package:mudmar_app/features/ai/ai_feedback.dart';

void main() {
  Widget frame(Widget child, {bool reducedMotion = false}) => MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reducedMotion),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 300, child: child),
        ),
      ),
    ),
  );

  testWidgets(
    'typewriter preserves layout, emoji clusters and full semantics',
    (tester) async {
      const text = 'أهلًا 👨‍👩‍👧‍👦 نساعدك تختار المكان المناسب لك';
      var completed = 0;
      await tester.pumpWidget(
        frame(
          AiTypewriterText(
            text: text,
            style: const TextStyle(fontSize: 16),
            animate: true,
            onComplete: () => completed++,
          ),
        ),
      );
      final initialHeight = tester
          .getSize(find.byType(AiTypewriterText))
          .height;
      await tester.pump(const Duration(milliseconds: 110));
      final partial = tester
          .widget<Text>(
            find.descendant(
              of: find.byType(Positioned),
              matching: find.byType(Text),
            ),
          )
          .data!;
      expect(partial, isNot(text));
      expect(
        partial.isEmpty ||
            text.characters.toList().asMap().keys.any(
              (i) => text.characters.take(i + 1).join() == partial,
            ),
        isTrue,
      );
      expect(tester.getSemantics(find.byType(AiTypewriterText)).label, text);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(
        tester.getSize(find.byType(AiTypewriterText)).height,
        initialHeight,
      );
      expect(completed, 1);
    },
  );

  testWidgets('typewriter can be skipped by tapping the reply', (tester) async {
    const text = 'Here are some places that fit your preferences.';
    await tester.pumpWidget(
      frame(
        AiTypewriterText(
          text: text,
          style: const TextStyle(fontSize: 16),
          animate: true,
          onComplete: () {},
        ),
      ),
    );
    await tester.tap(find.byType(AiTypewriterText));
    await tester.pump();
    expect(find.text(text), findsOneWidget);
    expect(find.byType(Positioned), findsNothing);
  });

  testWidgets('reduced motion shows the complete reply immediately', (
    tester,
  ) async {
    await tester.pumpWidget(
      frame(
        AiTypewriterText(
          text: 'Your complete reply',
          style: const TextStyle(fontSize: 16),
          animate: true,
          onComplete: () {},
        ),
        reducedMotion: true,
      ),
    );
    expect(find.text('Your complete reply'), findsOneWidget);
    expect(find.byType(Positioned), findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets(
    'progress follows real stages and offers cancellation after a delay',
    (tester) async {
      var cancelled = false;
      Widget progress(AiSearchStage stage) => frame(
        AiSearchFeedback(
          key: const ValueKey('request'),
          stage: stage,
          refining: false,
          onCancel: () => cancelled = true,
        ),
      );
      await tester.pumpWidget(progress(AiSearchStage.interpreting));
      expect(find.text('Give me a moment to think…'), findsOneWidget);
      expect(find.text('Cancel search'), findsNothing);
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpWidget(progress(AiSearchStage.searching));
      expect(find.text('Looking through your options…'), findsOneWidget);
      expect(find.text('Give me a moment to think…'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.text('Cancel search'));
      expect(cancelled, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'loading bubble rotates typewritten phrases and respects reduced motion',
    (tester) async {
      Widget progress({bool reducedMotion = false}) => frame(
        AiSearchFeedback(
          stage: AiSearchStage.interpreting,
          refining: false,
          onCancel: () {},
        ),
        reducedMotion: reducedMotion,
      );
      await tester.pumpWidget(progress());
      expect(
        tester.widget<AiTypewriterText>(find.byType(AiTypewriterText)).text,
        'Give me a moment to think…',
      );
      await tester.pump(const Duration(milliseconds: 3200));
      expect(
        tester.widget<AiTypewriterText>(find.byType(AiTypewriterText)).text,
        'Let me understand what suits you…',
      );
      expect(
        tester.widget<AiTypewriterText>(find.byType(AiTypewriterText)).animate,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(progress(reducedMotion: true));
      await tester.pump(const Duration(seconds: 7));
      expect(
        tester.widget<AiTypewriterText>(find.byType(AiTypewriterText)).text,
        'Give me a moment to think…',
      );
      expect(
        tester.widget<AiTypewriterText>(find.byType(AiTypewriterText)).animate,
        isFalse,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
