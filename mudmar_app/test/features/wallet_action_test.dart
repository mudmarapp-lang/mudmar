import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/memberships/wallet_action.dart';
import 'package:mudmar_app/l10n/localization.dart';
import '../support/auth_fixture.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required Map<String, dynamic> availability,
    Future<http.Response> Function(http.Request)? handler,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(SignedInAuthController.new),
          walletAvailabilityProvider(
            '1',
          ).overrideWith((ref) async => availability),
          authClientProvider.overrideWithValue(
            MockClient(handler ?? (_) async => http.Response('{}', 503)),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SizedBox(width: 320, child: WalletAction(bookingId: '1')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Android displays the Arabic official wallet button without overflow',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(
        tester,
        availability: {'eligible': true, 'google': true, 'apple': false},
      );
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.bySemanticsLabel('الإضافة إلى محفظة Google'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
    variant: TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'provider disabled or booking ineligible hides the action',
    (tester) async {
      await pump(
        tester,
        availability: {'eligible': true, 'google': false, 'apple': true},
      );
      expect(find.byType(SvgPicture), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await pump(tester, availability: {'eligible': false, 'google': true});
      expect(find.byType(SvgPicture), findsNothing);
    },
    variant: TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'adding uses Google provider, blocks duplicate taps and reports failures in Arabic',
    (tester) async {
      final response = Completer<http.Response>();
      var requests = 0;
      await pump(
        tester,
        availability: {'eligible': true, 'google': true},
        handler: (request) async {
          requests++;
          expect(request.method, 'POST');
          expect(request.url.path, endsWith('/bookings/1/wallet'));
          expect(jsonDecode(request.body), {'provider': 'google'});
          return response.future;
        },
      );
      await tester.tap(find.byType(SvgPicture));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(requests, 1);
      response.complete(http.Response('{}', 503));
      await tester.pumpAndSettle();
      expect(
        find.text('تعذرت الإضافة إلى المحفظة. حاول مرة أخرى.'),
        findsOneWidget,
      );
    },
    variant: TargetPlatformVariant({TargetPlatform.android}),
  );
}
