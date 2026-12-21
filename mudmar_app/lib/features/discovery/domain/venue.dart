import '../../../l10n/localization.dart';
import 'package:intl/intl.dart';
import 'place_details.dart';
import 'opening_hours.dart';
import '../../../core/location/location_service.dart';

const homeVenueRadiusKm = 15.0;
const defaultNearbyRadiusKm = 5.0;
const maxNearbyRadiusKm = 15.0;
const maxSearchRadiusKm = 30.0;

typedef CourtQuote = ({PlaceResource resource, PlaceSlot slot});

class Venue {
  const Venue({
    required this.id,
    required this.name,
    required this.district,
    required this.price,
    required this.rating,
    required this.distance,
    required this.image,
    this.category = 'أندية رياضية',
    this.openNow = true,
    this.city = 'الرياض',
    this.priceDurationDays,
    this.priceUnit = 'شهر',
    this.amenities = const [],
    this.amenityDetails = const [],
    this.reviewCount = 0,
    this.description = '',
    this.visitCount = 0,
    this.isRecommended = false,
    this.point,
    this.photos = const [],
    this.packages = const [],
    this.packageCount,
    this.bookingType = 'packages',
    this.section = 'both',
    this.phone = '',
    this.whatsapp = '',
    this.address = '',
    this.openingHours = const [],
    this.imageCount = 0,
    this.reviewPreview = '',
    this.quotes = const [],
  });
  final List<CourtQuote> quotes;
  final List<PlacePhoto> photos;
  final List<PlacePackage> packages;
  final int? packageCount;
  bool get hasSinglePackage =>
      packages.length == 1 && (packageCount ?? packages.length) == 1;
  final String bookingType, section, phone, whatsapp, address, reviewPreview;
  final List<OpeningPeriod> openingHours;
  WeeklyHours get schedule => WeeklyHours(openingHours);
  final int imageCount;
  final GeoPoint? point;
  final String id, name, district, image, category;
  final int? price;
  final int reviewCount;
  final int visitCount;
  final String description;
  final bool isRecommended;
  final double? rating, distance;
  final String city, priceUnit;
  final int? priceDurationDays;
  String get pricePeriod => quotes.isNotEmpty
      ? "slot-${quotes.first.resource.durations.first}"
      : priceDurationDays?.toString() ??
            switch (priceUnit) {
              'شهر' || 'month' => '30',
              'سنة' || 'year' => '365',
              'باقة' || 'package' => 'package',
              _ => priceUnit,
            };
  String priceUnitLabel(AppLocalizations l10n) => switch (pricePeriod) {
    '30' => l10n.month,
    '365' => l10n.year,
    'package' => l10n.package,
    _ =>
      priceDurationDays == null
          ? priceUnit
          : l10n.days(
              formatNumber(priceDurationDays!, l10n.localeName),
              priceDurationDays!,
            ),
  };
  final List<String> amenities;
  final List<VenueAmenity> amenityDetails;
  final bool openNow;
  String ratingLabel(AppLocalizations l10n) =>
      rating == null ? l10n.noReviewsYet : rating!.toStringAsFixed(1);
  String locationLabel(AppLocalizations l10n) =>
      [
        district,
        city,
      ].where((part) => part.isNotEmpty).join(l10n.formattedValue) +
      (distance == null ? '' : ' · ${formatDistance(distance!, l10n)}');
  String priceLabel(AppLocalizations l10n) => quotes.isNotEmpty
      ? l10n.sar2(formatNumber(quotes.first.slot.price, l10n.localeName))
      : price == null
      ? l10n.priceUnavailable
      : l10n.sar(
          (formatNumber(price!, l10n.localeName)).toString(),
          (priceUnit.isEmpty ? '' : ' / ${priceUnitLabel(l10n)}').toString(),
        );
}

String formatDistance(double kilometers, AppLocalizations l10n) {
  if (kilometers < 1) {
    return l10n.meters(
      formatNumber((kilometers * 1000).round(), l10n.localeName),
    );
  }
  return l10n.km2(formatNumber(kilometers, l10n.localeName));
}

String formatNumber(num value, [String locale = 'ar']) {
  final formatted = NumberFormat('0.#', 'en').format(value);
  return locale.startsWith('ar') ? _arabicDigits(formatted) : formatted;
}

String _arabicDigits(String value) => value.replaceAllMapped(
  RegExp(r'[0-9.]'),
  (match) => match[0] == '.' ? '٫' : '٠١٢٣٤٥٦٧٨٩'[int.parse(match[0]!)],
);

enum VenueSort {
  distance,
  rating,
  price;

  String label(AppLocalizations l10n) => switch (this) {
    distance => l10n.nearestToYou,
    rating => l10n.highestRated,
    price => l10n.lowestPrice,
  };
  String description(AppLocalizations l10n) => switch (this) {
    distance => l10n.startWithPlacesClosestToYourLocation,
    rating => l10n.startWithTheHighestRatedPlaces,
    price => l10n.startWithTheLowestPrices,
  };
}

enum VenueCollection { all, recommended, mostVisited }

class VenueQuery {
  const VenueQuery({
    this.text = '',
    this.favoritesOnly = false,
    this.assistantSort,
    this.slotDate,
    this.slotTime,
    this.slotBudget,
    this.minutes,
    this.bookingType,
    this.category,
    this.sort = VenueSort.distance,
    this.openNow = false,
    this.radius = 5,
    this.origin,
    this.nearby = false,
    this.collection = VenueCollection.all,
    this.filters = const VenueFilters(),
  });
  final String? assistantSort, slotDate, slotTime;
  final int? slotBudget, minutes;
  final bool favoritesOnly;
  final String? bookingType;
  final VenueFilters filters;
  final String text;
  final String? category;
  final VenueSort sort;
  final bool openNow;
  final double radius;
  final GeoPoint? origin;
  final bool nearby;
  final VenueCollection collection;
  VenueQuery copyWith({
    String? text,
    String? category,
    VenueSort? sort,
    bool? openNow,
    double? radius,
    bool clearCategory = false,
    GeoPoint? origin,
    bool? nearby,
    VenueCollection? collection,
    VenueFilters? filters,
  }) => VenueQuery(
    assistantSort: assistantSort,
    slotDate: slotDate,
    slotTime: slotTime,
    slotBudget: slotBudget,
    minutes: minutes,
    favoritesOnly: favoritesOnly,
    bookingType: bookingType,
    text: text ?? this.text,
    category: clearCategory ? null : category ?? this.category,
    sort: sort ?? this.sort,
    openNow: openNow ?? this.openNow,
    radius: radius ?? this.radius,
    origin: origin ?? this.origin,
    nearby: nearby ?? this.nearby,
    collection: collection ?? this.collection,
    filters: filters ?? this.filters,
  );
}

abstract interface class VenueRepository {
  void clearCache();
  Future<List<Venue>> search(VenueQuery query);
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  });
  Future<List<VenueCategory>> categories();
  Future<List<VenueAmenity>> amenities();
  Future<Venue> openPlace(String id);
}

class VenueCategory {
  const VenueCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.description = '',
  });
  final String id, name, slug, description;
  String get iconAsset => switch (slug) {
    'gym' => '131_4795_imgIconDumbbell',
    'football' => '131_4795_imgSoccerBall',
    'padel' || 'tennis' => '131_4795_imgRacket',
    _ => '131_4795_imgCategoryIcon',
  };
}

class VenuePage {
  const VenuePage({
    required this.items,
    required this.total,
    this.nextPage,
    this.alternatives = const {},
    this.watch,
  });
  final Map<String, dynamic> alternatives;
  final String? watch;
  final List<Venue> items;
  final int total;
  final int? nextPage;
}

/// Immutable filter draft shared by the sheet, full page, and API requests.
class VenueFilters {
  const VenueFilters({
    this.amenities = const {},
    this.section,
    this.minRating,
    this.minPrice,
    this.maxPrice,
    this.durationDays,
    this.open24Hours = false,
  });
  final Set<String> amenities;
  final String? section;
  final double? minRating;
  final int? minPrice, maxPrice, durationDays;
  final bool open24Hours;
  VenueFilters copyWith({
    Set<String>? amenities,
    String? section,
    double? minRating,
    int? minPrice,
    int? maxPrice,
    int? durationDays,
    bool? open24Hours,
    bool clearSection = false,
    bool clearRating = false,
    bool clearPrice = false,
    bool clearDuration = false,
  }) => VenueFilters(
    amenities: Set.unmodifiable(amenities ?? this.amenities),
    section: clearSection ? null : section ?? this.section,
    minRating: clearRating ? null : minRating ?? this.minRating,
    minPrice: clearPrice ? null : minPrice ?? this.minPrice,
    maxPrice: clearPrice ? null : maxPrice ?? this.maxPrice,
    durationDays: clearDuration ? null : durationDays ?? this.durationDays,
    open24Hours: open24Hours ?? this.open24Hours,
  );
}

class VenueAmenity {
  const VenueAmenity({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
  });
  final String id, name, slug;
  final String? icon;
}
