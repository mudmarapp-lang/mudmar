import 'package:intl/intl.dart';
import 'place_details.dart';
import 'opening_hours.dart';
import '../../../core/location/location_service.dart';

const homeVenueRadiusKm = 15.0;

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
    this.priceUnit = 'شهر',
    this.amenities = const [],
    this.reviewCount = 0,
    this.description = '',
    this.visitCount = 0,
    this.isRecommended = false,
    this.point,
    this.photos = const [],
    this.packages = const [],
    this.bookingType = 'packages',
    this.section = 'both',
    this.phone = '',
    this.whatsapp = '',
    this.address = '',
    this.openingHours = const [],
    this.imageCount = 0,
    this.reviewPreview = '',
  });
  final List<PlacePhoto> photos;
  final List<PlacePackage> packages;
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
  final List<String> amenities;
  final bool openNow;
  String get ratingLabel =>
      rating == null ? 'لا توجد تقييمات بعد' : rating!.toStringAsFixed(1);
  String get location =>
      [district, city].where((part) => part.isNotEmpty).join('، ') +
      (distance == null ? '' : ' · ${arabicNumber(distance!)} كم');
  String get priceLabel => price == null
      ? 'السعر غير متاح'
      : '${arabicNumber(price!)} ر.س${priceUnit.isEmpty ? '' : ' / $priceUnit'}';
}

String arabicNumber(num value) =>
    _arabicDigits(NumberFormat('0.#', 'en').format(value));

String _arabicDigits(String value) => value.replaceAllMapped(
  RegExp(r'[0-9.]'),
  (match) => match[0] == '.' ? '٫' : '٠١٢٣٤٥٦٧٨٩'[int.parse(match[0]!)],
);

enum VenueSort {
  distance('الأقرب إليك', 'ابدأ بالأماكن الأقرب إلى موقعك'),
  rating('الأعلى تقييمًا', 'ابدأ بالأماكن ذات التقييم الأعلى'),
  price('الأقل سعرًا', 'ابدأ بالأسعار الأقل');

  const VenueSort(this.label, this.description);
  final String label, description;
}

enum VenueCollection { all, recommended, mostVisited }

class VenueQuery {
  const VenueQuery({
    this.text = '',
    this.favoritesOnly = false,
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
  const VenuePage({required this.items, required this.total, this.nextPage});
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
  });
  final String id, name, slug;
}
