import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/favorite_entity.dart';

abstract class IFavoritesRepository {
  Future<Either<Failure, List<FavoriteEntity>>> getFavorites({int page = 1, int limit = 10});
  Future<Either<Failure, bool>> getFavoriteStatus(String listingId);
  Future<Either<Failure, void>> toggleFavorite(String listingId);
}
