import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/core/di/providers.dart';
import 'package:Mudmar_app/core/usecases/usecase.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/datasources/subscriptions_remote_datasource.dart';
import '../../data/repositories/subscriptions_repository_impl.dart';
import '../../domain/entities/subscription_entity.dart';
import '../../domain/repositories/i_subscriptions_repository.dart';
import '../../domain/usecases/get_my_subscriptions_usecase.dart';

// --- Providers ---

final subscriptionsRemoteDataSourceProvider =
    Provider<SubscriptionsRemoteDataSource>((ref) {
      final dioClient = ref.read(dioClientProvider);
      return SubscriptionsRemoteDataSource(dioClient);
    });

final subscriptionsRepositoryProvider = Provider<ISubscriptionsRepository>((
  ref,
) {
  final remoteSource = ref.read(subscriptionsRemoteDataSourceProvider);
  return SubscriptionsRepositoryImpl(remoteSource);
});

final getMySubscriptionsUseCaseProvider = Provider<GetMySubscriptionsUseCase>((
  ref,
) {
  final repository = ref.read(subscriptionsRepositoryProvider);
  return GetMySubscriptionsUseCase(repository);
});

// --- Controller ---

class SubscriptionsController
    extends StateNotifier<AsyncValue<List<SubscriptionEntity>>> {
  final GetMySubscriptionsUseCase _getMySubscriptionsUseCase;

  SubscriptionsController(this._getMySubscriptionsUseCase)
    : super(const AsyncValue.loading()) {
    fetchSubscriptions();
  }

  Future<void> fetchSubscriptions() async {
    state = const AsyncValue.loading();
    final result = await _getMySubscriptionsUseCase(const NoParams());

    if (!mounted) return;

    result.fold(
      (failure) =>
          state = AsyncValue.error(failure.message, StackTrace.current),
      (subscriptions) => state = AsyncValue.data(subscriptions),
    );
  }
}

final subscriptionsControllerProvider =
    StateNotifierProvider<
      SubscriptionsController,
      AsyncValue<List<SubscriptionEntity>>
    >((ref) {
      final getMySubscriptions = ref.read(getMySubscriptionsUseCaseProvider);
      return SubscriptionsController(getMySubscriptions);
    });
