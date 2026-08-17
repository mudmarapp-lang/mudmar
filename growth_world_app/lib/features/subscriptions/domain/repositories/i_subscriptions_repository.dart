import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/subscription_entity.dart';

abstract class ISubscriptionsRepository {
  Future<Either<Failure, List<SubscriptionEntity>>> getMySubscriptions({int page = 1, int limit = 10});

  Future<Either<Failure, SubscriptionEntity>> createSubscription({
    required String listingSlug,
    required String packageId,
    required String paymentMethod,
    String? notes,
  });

  Future<Either<Failure, List<SubscriptionEntity>>> getPendingSubscriptions({String? listingId});

  Future<Either<Failure, SubscriptionEntity>> activateSubscription(String subscriptionId);

  Future<Either<Failure, void>> rejectSubscription(String subscriptionId);

  Future<Either<Failure, Map<String, dynamic>>> verifyAccessCode({
    required String accessCode,
    String? listingId,
  });
}
