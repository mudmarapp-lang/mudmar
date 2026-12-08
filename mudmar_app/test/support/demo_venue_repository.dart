import 'package:mudmar_app/features/discovery/domain/venue.dart';

/// Explicit fixture data until the backend contract is connected.
/// The presentation layer depends only on VenueRepository.
class DemoVenueRepository implements VenueRepository {
  @override
  void clearCache() {}
  static const _names = [
    'وقت اللياقة — الياسمين',
    'أرينا — المعذر',
    'بيور جيم — النرجس',
    'هلا فتنس — الصحافة',
    'وقت اللياقة — الملقا',
    'بيور جيم — الياسمين',
    'وقت اللياقة — النرجس',
    'هلا فتنس — الملقا',
    'أرينا — الرياض',
    'بيور جيم — الصحافة',
  ];
  static final venues = List<Venue>.generate(
    10,
    (i) => Venue(
      id: 'venue-$i',
      name: _names[i],
      district: _names[i].split(' — ').last,
      price: [299, 349, 249, 279, 299, 249, 299, 279, 349, 249][i],
      rating: [4.8, 4.7, 4.6, 4.5, 4.8, 4.6, 4.7, 4.5, 4.7, 4.6][i],
      distance: 1.2 + i * .4,
      image: i.isEven
          ? 'assets/design/4_43_imgGymPhoto.png'
          : 'assets/design/4_43_imgGymPhoto1.png',
    ),
  );
  @override
  Future<List<VenueCategory>> categories() async => const [
    VenueCategory(id: '1', name: 'أندية رياضية', slug: 'gym'),
    VenueCategory(id: '2', name: 'ملاعب بادل', slug: 'padel'),
  ];
  @override
  Future<List<Venue>> search(VenueQuery query) async {
    final text = query.text.trim().toLowerCase();
    final result = venues
        .where(
          (v) =>
              (text.isEmpty ||
                  '${v.name} ${v.category} ${v.district}'
                      .toLowerCase()
                      .contains(text)) &&
              (query.category == null || v.category == query.category) &&
              (!query.openNow || v.openNow) &&
              (v.distance ?? 0) <= query.radius,
        )
        .toList();
    switch (query.sort) {
      case VenueSort.rating:
        result.sort((a, b) => (b.rating ?? -1).compareTo(a.rating ?? -1));
      case VenueSort.price:
        result.sort((a, b) => (a.price ?? 0).compareTo(b.price ?? 0));
      case VenueSort.relevance:
        break;
      case VenueSort.distance:
        result.sort(
          (a, b) => (a.distance ?? double.infinity).compareTo(
            b.distance ?? double.infinity,
          ),
        );
        break;
    }
    return result;
  }
}
