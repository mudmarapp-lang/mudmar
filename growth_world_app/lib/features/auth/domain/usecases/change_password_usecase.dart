import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/i_auth_repository.dart';

class ChangePasswordUseCase
    implements UseCase<void, Map<String, dynamic>> {
  final IAuthRepository repository;

  ChangePasswordUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(Map<String, dynamic> params) async {
    return await repository.changePassword(params);
  }
}
