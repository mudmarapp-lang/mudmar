import 'package:flutter_test/flutter_test.dart';
import '../../support/demo_venue_repository.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';

void main() {
  final repository = DemoVenueRepository();
  test('search trims text and matches Arabic names', () async {
    final result = await repository.search(
      const VenueQuery(text: '  النرجس  '),
    );
    expect(result, hasLength(2));
    expect(result.every((v) => v.name.contains('النرجس')), isTrue);
  });
  test('unavailable query and category return empty results', () async {
    expect(
      await repository.search(const VenueQuery(text: 'غير موجود')),
      isEmpty,
    );
    expect(
      await repository.search(const VenueQuery(category: 'ملاعب بادل')),
      isEmpty,
    );
  });
  test('radius limits results and price sort orders numerically', () async {
    final nearby = await repository.search(
      const VenueQuery(radius: 2, nearby: true),
    );
    expect(nearby.every((v) => (v.distance ?? 0) <= 2), isTrue);
    final prices = await repository.search(
      const VenueQuery(sort: VenueSort.price),
    );
    expect(prices.first.price, 249);
    expect(prices.last.price, 349);
  });
  test('rating sort preserves source ordering', () async {
    final ratings = await repository.search(
      const VenueQuery(sort: VenueSort.rating),
    );
    expect(ratings.first.rating, 4.8);
    final original = await repository.search(const VenueQuery());
    expect(original.first.id, 'venue-0');
  });
}
