import 'package:dartz/dartz.dart';
import 'package:Mudmar_app/core/usecases/usecase.dart';
import '../../../../core/error/failures.dart';
import '../repositories/i_favorites_repository.dart';

class GetFavoriteStatusUseCase implements UseCase<bool, String> {
  final IFavoritesRepository repository;

  GetFavoriteStatusUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(String listingId) {
    return repository.getFavoriteStatus(listingId);
  }
}
