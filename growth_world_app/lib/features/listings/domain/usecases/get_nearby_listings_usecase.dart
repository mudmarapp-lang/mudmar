import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/listing_entity.dart';
import '../repositories/i_listings_repository.dart';

class GetNearbyListingsUseCase {
  final IListingsRepository repository;

  GetNearbyListingsUseCase(this.repository);

  Future<Either<Failure, List<ListingEntity>>> call(GetNearbyListingsParams params) async {
    return await repository.getNearbyListings(
      lat: params.lat,
      lng: params.lng,
      limit: params.limit,
      maxKm: params.maxKm,
    );
  }
}

class GetNearbyListingsParams {
  final double lat;
  final double lng;
  final int limit;
  final double maxKm;

  GetNearbyListingsParams({
    required this.lat,
    required this.lng,
    this.limit = 20,
    this.maxKm = 10,
  });
}
