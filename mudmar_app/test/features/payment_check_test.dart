import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/features/memberships/online_payment.dart';
import 'package:mudmar_app/l10n/localization.dart';

void main() {
  for (final paid in [true, false]) {
    testWidgets(
      'waits three seconds before checking a ${paid ? "paid" : "failed"} payment',
      (tester) async {
        var checks = 0;
        String? result;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await showModalBottomSheet<String>(
                      context: context,
                      builder: (_) => PaymentCheckSheet(
                        check: () async {
                          checks++;
                          return {
                            'status': paid ? 'paid' : 'failed',
                            'confirmed': paid,
                            'retryable': true,
                          };
                        },
                      ),
                    );
                  },
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Start'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 2999));
        expect(find.text('Checking payment'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(checks, 0);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pumpAndSettle();
        expect(checks, 1);
        if (!paid) {
          expect(find.text('Payment failed'), findsOneWidget);
          await tester.tap(find.text('Try again'));
          await tester.pumpAndSettle();
        }
        expect(result, paid ? 'confirmed' : 'retry');
      },
    );
  }
}
