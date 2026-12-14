import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../repositories/i_listings_repository.dart';

class GetFeaturedListingsUseCase implements UseCase<List<ListingEntity>, NoParams> {
  final IListingsRepository repository;

  GetFeaturedListingsUseCase(this.repository);

  @override
  Future<Either<Failure, List<ListingEntity>>> call(NoParams params) async {
    return await repository.getFeaturedListings(limit: 10);
  }
}
