import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/i_auth_repository.dart';

class SetAccountTypeUseCase implements UseCase<String, String> {
  final IAuthRepository repository;

  SetAccountTypeUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(String role) async {
    return await repository.updateAccountType(role);
  }
}
