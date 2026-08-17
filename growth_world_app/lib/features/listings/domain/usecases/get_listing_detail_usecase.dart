import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../repositories/i_listings_repository.dart';

class GetListingDetailUseCase implements UseCase<ListingEntity, String> {
  final IListingsRepository repository;

  GetListingDetailUseCase(this.repository);

  @override
  Future<Either<Failure, ListingEntity>> call(String slugOrId) async {
    return await repository.getListingDetail(slugOrId);
  }
}
