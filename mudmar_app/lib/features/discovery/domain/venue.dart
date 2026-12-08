import 'package:intl/intl.dart';
import '../../../core/location/location_service.dart';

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
  });
  final String id, name, district, image, category;
  final int? price;
  final int reviewCount;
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
  relevance('الأكثر صلة', 'الترتيب الافتراضي'),
  distance('الأقرب إليك', 'ابدأ بالأماكن الأقرب إلى موقعك'),
  rating('الأعلى تقييمًا', 'ابدأ بالأماكن ذات التقييم الأعلى'),
  price('الأقل سعرًا', 'ابدأ بالأسعار الأقل');

  const VenueSort(this.label, this.description);
  final String label, description;
}

class VenueQuery {
  const VenueQuery({
    this.text = '',
    this.category,
    this.sort = VenueSort.relevance,
    this.openNow = false,
    this.radius = 10,
    this.origin,
    this.nearby = false,
  });
  final String text;
  final String? category;
  final VenueSort sort;
  final bool openNow;
  final double radius;
  final GeoPoint? origin;
  final bool nearby;
  VenueQuery copyWith({
    String? text,
    String? category,
    VenueSort? sort,
    bool? openNow,
    double? radius,
    bool clearCategory = false,
    GeoPoint? origin,
    bool? nearby,
  }) => VenueQuery(
    text: text ?? this.text,
    category: clearCategory ? null : category ?? this.category,
    sort: sort ?? this.sort,
    openNow: openNow ?? this.openNow,
    radius: radius ?? this.radius,
    origin: origin ?? this.origin,
    nearby: nearby ?? this.nearby,
  );
}

abstract interface class VenueRepository {
  void clearCache();
  Future<List<Venue>> search(VenueQuery query);
  Future<List<VenueCategory>> categories();
}

class VenueCategory {
  const VenueCategory({
    required this.id,
    required this.name,
    required this.slug,
  });
  final String id, name, slug;
  String get iconAsset => switch (slug) {
    'gym' => '131_4795_imgIconDumbbell',
    'football' => '131_4795_imgSoccerBall',
    'padel' || 'tennis' => '131_4795_imgRacket',
    _ => '131_4795_imgCategoryIcon',
  };
}
