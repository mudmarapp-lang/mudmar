import 'package:dartz/dartz.dart';
import 'package:Mudmar_app/features/listings/domain/entities/listing_entity.dart';
import '../../../../core/error/failures.dart';

abstract class IListingsRepository {
  Future<Either<Failure, List<ListingEntity>>> getListings({
    String? query,
    String? category,
    String? sort,
    int? page,
    int? limit,
  });
  Future<Either<Failure, List<ListingEntity>>> getFeaturedListings({
    int limit = 10,
  });
  Future<Either<Failure, ListingEntity>> getListingDetail(String slugOrId);
  Future<Either<Failure, List<ListingEntity>>> getNearbyListings({
    required double lat,
    required double lng,
    int limit = 20,
    double maxKm = 10,
  });
}
