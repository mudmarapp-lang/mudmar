import 'package:dartz/dartz.dart';
import 'package:Mudmar_app/core/usecases/usecase.dart';
import '../../../../core/error/failures.dart';
import '../repositories/i_favorites_repository.dart';

class ToggleFavoriteUseCase implements UseCase<void, String> {
  final IFavoritesRepository repository;

  ToggleFavoriteUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String listingId) {
    return repository.toggleFavorite(listingId);
  }
}
