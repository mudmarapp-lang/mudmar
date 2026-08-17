import '../../../../features/listings/domain/entities/listing_entity.dart';

class FavoriteEntity {
  final String id;
  final ListingEntity listing;

  FavoriteEntity({
    required this.id,
    required this.listing,
  });
}
