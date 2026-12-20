import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/l10n/localization.dart';

void main() {
  for (final (km, ar, en) in [
    (0.0, '٠ متر', '0 m'),
    (0.2, '٢٠٠ متر', '200 m'),
    (0.2376, '٢٣٨ متر', '238 m'),
    (0.999, '٩٩٩ متر', '999 m'),
    (1.0, '١ كم', '1 km'),
    (2.54, '٢٫٥ كم', '2.5 km'),
  ]) {
    test('formats $km km in Arabic and English', () async {
      for (final (lang, expected) in [('ar', ar), ('en', en)]) {
        final l = await AppLocalizations.delegate.load(Locale(lang));
        expect(formatDistance(km, l), expected);
        final venue = Venue(
          id: '1',
          name: 'A',
          district: 'B',
          price: null,
          rating: null,
          distance: km,
          image: '',
        );
        expect(venue.locationLabel(l), endsWith(' · $expected'));
      }
    });
  }
}
