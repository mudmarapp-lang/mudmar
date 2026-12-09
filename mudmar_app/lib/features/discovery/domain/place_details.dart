import '../../../l10n/localization.dart';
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
  String priceLabel(AppLocalizations l10n) =>
      l10n.sar2((formatNumber(price, l10n.localeName)).toString());
  String equivalent(AppLocalizations l10n) => days > 30
      ? l10n.aboutSarMonth(
          (formatNumber(
            (price / (days == 365 ? 12 : days / 30)).floor(),
            l10n.localeName,
          )).toString(),
        )
      : '${priceLabel(l10n)} / ${days == 30 ? l10n.month : l10n.days((formatNumber(days, l10n.localeName)).toString(), days)}';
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

enum PlaceSlotPeriod {
  morning,
  afternoon,
  evening;

  String label(AppLocalizations l10n) => switch (this) {
    morning => l10n.morningBookingPeriod,
    afternoon => l10n.afternoonBookingPeriod,
    evening => l10n.eveningBookingPeriod,
  };
}

class PlaceSlot {
  const PlaceSlot(this.start, this.end, this.price, this.available);
  final DateTime start, end;
  final int price;
  final bool available;
  DateTime get riyadhStart => start.toUtc().add(const Duration(hours: 3));
  PlaceSlotPeriod get period => riyadhStart.hour < 12
      ? PlaceSlotPeriod.morning
      : riyadhStart.hour < 17
      ? PlaceSlotPeriod.afternoon
      : PlaceSlotPeriod.evening;
  String timeLabel(AppLocalizations l10n) {
    final local = riyadhStart;
    return '${formatNumber(local.hour, l10n.localeName).padLeft(2, l10n.localeName == 'ar' ? '٠' : '0')}:${formatNumber(local.minute, l10n.localeName).padLeft(2, l10n.localeName == 'ar' ? '٠' : '0')}';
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
