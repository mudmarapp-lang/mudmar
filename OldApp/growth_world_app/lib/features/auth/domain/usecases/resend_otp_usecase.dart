import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/i_auth_repository.dart';

class ResendOtpUseCase implements UseCase<void, String> {
  final IAuthRepository repository;

  ResendOtpUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String email) async {
    return await repository.resendVerification(email);
  }
}
