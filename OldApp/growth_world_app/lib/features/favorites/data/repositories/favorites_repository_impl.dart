import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/favorite_entity.dart';
import '../../domain/repositories/i_favorites_repository.dart';
import '../datasources/favorites_remote_datasource.dart';

class FavoritesRepositoryImpl implements IFavoritesRepository {
  final FavoritesRemoteDataSource remoteDataSource;

  FavoritesRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<FavoriteEntity>>> getFavorites({int page = 1, int limit = 10}) async {
    try {
      final favorites = await remoteDataSource.getFavorites(page: page, limit: limit);
      return Right(favorites);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e) {
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }

  @override
  Future<Either<Failure, bool>> getFavoriteStatus(String listingId) async {
    try {
      final status = await remoteDataSource.getFavoriteStatus(listingId);
      return Right(status);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e) {
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }

  @override
  Future<Either<Failure, void>> toggleFavorite(String listingId) async {
    try {
      final status = await remoteDataSource.getFavoriteStatus(listingId);
      if (status) {
        await remoteDataSource.removeFavorite(listingId);
      } else {
        await remoteDataSource.addFavorite(listingId);
      }
      return const Right(null);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e) {
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }
}
