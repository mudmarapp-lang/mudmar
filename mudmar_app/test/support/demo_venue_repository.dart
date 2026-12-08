import 'package:mudmar_app/features/discovery/domain/venue.dart';

/// Explicit fixture data until the backend contract is connected.
/// The presentation layer depends only on VenueRepository.
class DemoVenueRepository implements VenueRepository {
  @override
  Future<List<VenueAmenity>> amenities() async => const [
    VenueAmenity(id: '1', name: 'مسبح', slug: 'pool'),
    VenueAmenity(id: '2', name: 'ساونا', slug: 'sauna'),
  ];
  final openedPlaces = <String>[];
  @override
  Future<Venue> openPlace(String id) async {
    openedPlaces.add(id);
    return venues.firstWhere((venue) => venue.id == id);
  }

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
      isRecommended: i.isEven,
      visitCount: i,
      image: i.isEven
          ? 'assets/design/4_43_imgGymPhoto.png'
          : 'assets/design/4_43_imgGymPhoto1.png',
    ),
  );
  @override
  Future<List<VenueCategory>> categories() async => const [
    VenueCategory(
      id: '1',
      name: 'أندية رياضية',
      slug: 'gym',
      description: 'لياقة، أجهزة وحصص جماعية',
    ),
    VenueCategory(
      id: '2',
      name: 'ملاعب بادل',
      slug: 'padel',
      description: 'باقات أو حجز بالتاريخ والوقت',
    ),
  ];
  @override
  Future<VenuePage> searchPage(
    VenueQuery query, {
    int page = 1,
    int perPage = 10,
  }) async {
    final all = await search(query);
    final start = (page - 1) * perPage;
    return VenuePage(
      items: all.skip(start).take(perPage).toList(),
      total: all.length,
      nextPage: start + perPage < all.length ? page + 1 : null,
    );
  }

  @override
  Future<List<Venue>> search(VenueQuery query) async {
    final text = query.text.trim().toLowerCase();
    final selectedCategory = (await categories())
        .where(
          (category) =>
              category.slug == query.category ||
              category.id == query.category ||
              category.name == query.category,
        )
        .firstOrNull;
    final categoryName = selectedCategory?.name ?? query.category;
    final result = venues
        .where(
          (v) =>
              (text.isEmpty ||
                  '${v.name} ${v.category} ${v.district}'
                      .toLowerCase()
                      .contains(text)) &&
              (query.category == null || v.category == categoryName) &&
              (!query.openNow || v.openNow) &&
              (!query.nearby || (v.distance ?? 0) <= query.radius) &&
              (query.collection != VenueCollection.recommended ||
                  v.isRecommended),
        )
        .toList();
    switch (query.sort) {
      case VenueSort.rating:
        result.sort((a, b) => (b.rating ?? -1).compareTo(a.rating ?? -1));
      case VenueSort.price:
        result.sort((a, b) => (a.price ?? 0).compareTo(b.price ?? 0));
      case VenueSort.distance:
        result.sort(
          (a, b) => (a.distance ?? double.infinity).compareTo(
            b.distance ?? double.infinity,
          ),
        );
        break;
    }
    if (query.collection == VenueCollection.mostVisited) {
      result.sort((a, b) => b.visitCount.compareTo(a.visitCount));
    }
    return result;
  }
}
