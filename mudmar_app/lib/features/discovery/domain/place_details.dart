import 'venue.dart';

/// Detail data retains server IDs and whole-riyal prices through selection.
class PlacePackage {
  const PlacePackage({
    required this.id,
    required this.name,
    required this.price,
    required this.days,
    this.description = '',
  });
  final String id, name, description;
  final int price, days;
  String get priceLabel => '${arabicNumber(price)} ر.س';
  String get equivalent => days > 30
      ? 'حوالي ${arabicNumber((price / (days == 365 ? 12 : days / 30)).floor())} ر.س / شهر'
      : '$priceLabel / ${days == 30 ? 'شهر' : '${arabicNumber(days)} يوم'}';
  factory PlacePackage.fromJson(Map<String, dynamic> row) => PlacePackage(
    id: '${row['id']}',
    name: row['name'] as String,
    price: row['price_riyal'] as int,
    days: row['validity_days'] as int,
    description: row['description'] as String? ?? '',
  );
}

class PlacePhoto {
  const PlacePhoto(this.url, this.caption);
  final String url, caption;
}

class DetailPage<T> {
  const DetailPage(this.items, this.total, this.nextPage);
  final List<T> items;
  final int total;
  final int? nextPage;
}

class PlaceResource {
  const PlaceResource(this.id, this.name, this.durations);
  final String id, name;
  final List<int> durations;
}

class PlaceSlot {
  const PlaceSlot(this.start, this.end, this.price, this.available);
  final DateTime start, end;
  final int price;
  final bool available;
  String get timeLabel {
    final local = start.toUtc().add(const Duration(hours: 3));
    return '${arabicNumber(local.hour).padLeft(2, '٠')}:${arabicNumber(local.minute).padLeft(2, '٠')}';
  }
}

abstract interface class PlaceDetailsRepository {
  Future<DetailPage<PlacePackage>> packages(String id, {int page = 1});
  Future<DetailPage<PlacePhoto>> photos(String id, {int page = 1});
  Future<DetailPage<Venue>> branches(
    String id, {
    int page = 1,
    double? latitude,
    double? longitude,
  });
  Future<DetailPage<PlaceResource>> resources(String id, {int page = 1});
  Future<DetailPage<PlaceSlot>> slots(
    String resourceId,
    DateTime date,
    int duration, {
    int page = 1,
  });
}
