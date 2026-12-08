import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:mudmar_app/core/location/address_service.dart';

void main() {
  test(
    'city and neighborhood labels use geocoded areas without street or duplicates',
    () {
      expect(
        AreaAddress.fromPlacemark(
          const geo.Placemark(
            locality: 'الرياض',
            subLocality: 'الياسمين',
            street: 'شارع خاص',
          ),
        ).label,
        'الرياض · الياسمين',
      );
      expect(
        const AreaAddress(city: 'الرياض', neighborhood: 'الرياض').label,
        'الرياض',
      );
      expect(const AreaAddress(city: 'الرياض').label, 'الرياض');
    },
  );
}
