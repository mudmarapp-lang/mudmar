import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/i_auth_repository.dart';

class UpdateProfileUseCase
    implements UseCase<UserEntity, Map<String, dynamic>> {
  final IAuthRepository repository;

  UpdateProfileUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(Map<String, dynamic> params) async {
    return await repository.updateProfile(params);
  }
}
