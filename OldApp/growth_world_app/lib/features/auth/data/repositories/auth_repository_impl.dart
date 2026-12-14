import 'dart:developer';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements IAuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, String>> login(String email, String password) async {
    try {
      final token = await remoteDataSource.login(email, password);
      return Right(token);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      log('login Error: $e\n$stackTrace');
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }

  @override
  Future<Either<Failure, void>> register(Map<String, dynamic> data) async {
    try {
      await remoteDataSource.register(data);
      return const Right(null);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      print('register Error: $e\n$stackTrace');
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }

  @override
  Future<Either<Failure, String>> verifyEmail(String email, String otp) async {
    try {
      final token = await remoteDataSource.verifyEmail(email, otp);
      return Right(token);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      print('verifyEmail Error: $e\n$stackTrace');
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }

  @override
  Future<Either<Failure, void>> resendVerification(String email) async {
    try {
      await remoteDataSource.resendVerification(email);
      return const Right(null);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      print('resendVerification Error: $e\n$stackTrace');
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }

  @override
  Future<Either<Failure, String>> updateAccountType(String role) async {
    try {
      final token = await remoteDataSource.updateAccountType(role);
      return Right(token);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      print('updateAccountType Error: $e\n$stackTrace');
      return Left(ServerFailure('An unexpected error occurred'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> getMe() async {
    try {
      final userModel = await remoteDataSource.getMe();
      return Right(userModel);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      print('getMe Error: $e\n$stackTrace');
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    try {
      final userModel = await remoteDataSource.updateProfile(data);
      return Right(userModel);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      print('updateProfile Error: $e\n$stackTrace');
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> patchUserPreferences(
    Map<String, dynamic> data,
  ) async {
    try {
      final userModel = await remoteDataSource.patchUserPreferences(data);
      return Right(userModel);
    } on DioException catch (e) {
      if (e.error is AppException) {
        return Left(ServerFailure((e.error as AppException).message));
      }
      return Left(ServerFailure(e.message ?? 'An unexpected error occurred'));
    } catch (e, stackTrace) {
      print('patchUserPreferences Error: $e\n$stackTrace');
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> changePassword(Map<String, dynamic> data) async {
    try {
      await remoteDataSource.changePassword(data);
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
