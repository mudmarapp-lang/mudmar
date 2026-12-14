import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/subscription_entity.dart';
import '../../domain/repositories/i_subscriptions_repository.dart';
import '../datasources/subscriptions_remote_datasource.dart';

class SubscriptionsRepositoryImpl implements ISubscriptionsRepository {
  final SubscriptionsRemoteDataSource remoteDataSource;

  SubscriptionsRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<SubscriptionEntity>>> getMySubscriptions({int page = 1, int limit = 10}) async {
    try {
      final subscriptions = await remoteDataSource.getMySubscriptions(page: page, limit: limit);
      return Right(subscriptions);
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
  Future<Either<Failure, SubscriptionEntity>> createSubscription({
    required String listingSlug,
    required String packageId,
    required String paymentMethod,
    String? notes,
  }) async {
    try {
      final subscription = await remoteDataSource.createSubscription(
        listingSlug: listingSlug,
        packageId: packageId,
        paymentMethod: paymentMethod,
        notes: notes,
      );
      return Right(subscription);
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
  Future<Either<Failure, List<SubscriptionEntity>>> getPendingSubscriptions({String? listingId}) async {
    try {
      final subscriptions = await remoteDataSource.getPendingSubscriptions(listingId: listingId);
      return Right(subscriptions);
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
  Future<Either<Failure, SubscriptionEntity>> activateSubscription(String subscriptionId) async {
    try {
      final subscription = await remoteDataSource.activateSubscription(subscriptionId);
      return Right(subscription);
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
  Future<Either<Failure, void>> rejectSubscription(String subscriptionId) async {
    try {
      await remoteDataSource.rejectSubscription(subscriptionId);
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

  @override
  Future<Either<Failure, Map<String, dynamic>>> verifyAccessCode({
    required String accessCode,
    String? listingId,
  }) async {
    try {
      final result = await remoteDataSource.verifyAccessCode(
        accessCode: accessCode,
        listingId: listingId,
      );
      return Right(result);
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
