import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract class IAuthRepository {
  Future<Either<Failure, String>> login(String email, String password);
  Future<Either<Failure, void>> register(Map<String, dynamic> data);
  Future<Either<Failure, String>> verifyEmail(String email, String otp);
  Future<Either<Failure, void>> resendVerification(String email);
  Future<Either<Failure, String>> updateAccountType(String role);
  Future<Either<Failure, UserEntity>> getMe();
  Future<Either<Failure, UserEntity>> updateProfile(Map<String, dynamic> data);
  Future<Either<Failure, UserEntity>> patchUserPreferences(Map<String, dynamic> data);
  Future<Either<Failure, void>> changePassword(Map<String, dynamic> data);
}
