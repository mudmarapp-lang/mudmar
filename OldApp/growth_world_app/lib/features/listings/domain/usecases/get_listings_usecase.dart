import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../repositories/i_listings_repository.dart';

class GetListingsUseCase implements UseCase<List<ListingEntity>, GetListingsParams> {
  final IListingsRepository repository;

  GetListingsUseCase(this.repository);

  @override
  Future<Either<Failure, List<ListingEntity>>> call(GetListingsParams params) async {
    return await repository.getListings(
      query: params.query,
      category: params.category,
      sort: params.sort,
      page: params.page,
      limit: params.limit,
    );
  }
}

class GetListingsParams {
  final String? query;
  final String? category;
  final String? sort;
  final int? page;
  final int? limit;

  GetListingsParams({this.query, this.category, this.sort, this.page, this.limit});
}
