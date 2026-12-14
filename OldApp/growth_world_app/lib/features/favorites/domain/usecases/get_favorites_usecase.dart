import 'package:dartz/dartz.dart';
import 'package:Mudmar_app/core/usecases/usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/favorite_entity.dart';
import '../repositories/i_favorites_repository.dart';

class GetFavoritesUseCase implements UseCase<List<FavoriteEntity>, NoParams> {
  final IFavoritesRepository repository;

  GetFavoritesUseCase(this.repository);

  @override
  Future<Either<Failure, List<FavoriteEntity>>> call(NoParams params) {
    return repository.getFavorites(page: 1, limit: 100);
  }
}
