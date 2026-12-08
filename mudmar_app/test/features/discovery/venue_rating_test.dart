import 'package:mudmar_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/presentation/widgets/venue_card.dart';

void main() {
  for (final (rating, label) in [
    (4.5, '4.5'),
    (5.0, '5.0'),
    (4.34, '4.3'),
    (0.0, '0.0'),
  ]) {
    final venue = Venue(
      id: 'rated',
      name: 'مكان',
      district: 'الياسمين',
      price: 299,
      rating: rating,
      reviewCount: 1280,
      distance: null,
      image: '',
    );
    for (final nearby in [false, true]) {
      testWidgets(
        '$rating shows ${nearby ? 'rating and count on nearby card' : 'rating only in carousel badge'}',
        (tester) async {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('ar'),
                home: Scaffold(
                  body: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Center(
                      child: VenueCard(venue, nearby: nearby, compact: !nearby),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(
            find.text(nearby ? '$label من ٥ · ١٢٨٠ تقييم' : label),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
