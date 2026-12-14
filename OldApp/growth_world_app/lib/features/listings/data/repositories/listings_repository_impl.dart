import 'dart:developer';

import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import 'package:dio/dio.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/repositories/i_listings_repository.dart';
import '../datasources/listings_remote_datasource.dart';

class ListingsRepositoryImpl implements IListingsRepository {
  final ListingsRemoteDataSource remoteDataSource;

  ListingsRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<ListingEntity>>> getListings({String? query, String? category, String? sort, int? page, int? limit}) async {
    try {
      final models = await remoteDataSource.getListings(query: query, category: category, sort: sort, page: page, limit: limit);
      log("[ListingsRepositoryImpl]: getListings models: ${models.toString()}");
      return Right(models);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e) {
      return Left(ServerFailure('An unexpected error occurred: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, ListingEntity>> getListingDetail(String slugOrId) async {
    try {
      final model = await remoteDataSource.getListingDetail(slugOrId);
      return Right(model);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e) {
      return Left(ServerFailure('An unexpected error occurred: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, List<ListingEntity>>> getFeaturedListings({int limit = 10}) async {
    try {
      final models = await remoteDataSource.getFeaturedListings(limit: limit);
      return Right(models);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e) {
      return Left(ServerFailure('An unexpected error occurred: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, List<ListingEntity>>> getNearbyListings({required double lat, required double lng, int limit = 20, double maxKm = 10}) async {
    try {
      final models = await remoteDataSource.getNearbyListings(lat: lat, lng: lng, limit: limit, maxKm: maxKm);
      return Right(models);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e) {
      return Left(ServerFailure('An unexpected error occurred: ${e.toString()}'));
    }
  }
}
