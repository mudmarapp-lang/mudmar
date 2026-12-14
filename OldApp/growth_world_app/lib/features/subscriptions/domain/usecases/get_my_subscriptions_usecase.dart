import 'package:dartz/dartz.dart';
import 'package:Mudmar_app/core/usecases/usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/subscription_entity.dart';
import '../repositories/i_subscriptions_repository.dart';

class GetMySubscriptionsUseCase
    implements UseCase<List<SubscriptionEntity>, NoParams> {
  final ISubscriptionsRepository repository;

  GetMySubscriptionsUseCase(this.repository);

  @override
  Future<Either<Failure, List<SubscriptionEntity>>> call(NoParams params) {
    return repository.getMySubscriptions(page: 1, limit: 100);
  }
}
