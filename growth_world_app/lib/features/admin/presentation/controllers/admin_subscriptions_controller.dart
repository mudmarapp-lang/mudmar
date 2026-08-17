import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/subscriptions/domain/entities/subscription_entity.dart';
import '../../../../features/subscriptions/domain/repositories/i_subscriptions_repository.dart';
import '../../../../features/subscriptions/presentation/controllers/subscriptions_controller.dart';

class AdminSubscriptionsState {
  final bool isLoading;
  final String? error;
  final List<SubscriptionEntity> pendingSubscriptions;

  const AdminSubscriptionsState({
    this.isLoading = false,
    this.error,
    this.pendingSubscriptions = const [],
  });

  AdminSubscriptionsState copyWith({
    bool? isLoading,
    String? error,
    List<SubscriptionEntity>? pendingSubscriptions,
  }) {
    return AdminSubscriptionsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      pendingSubscriptions: pendingSubscriptions ?? this.pendingSubscriptions,
    );
  }
}

class AdminSubscriptionsController extends StateNotifier<AdminSubscriptionsState> {
  final ISubscriptionsRepository _repository;

  AdminSubscriptionsController(this._repository) : super(const AdminSubscriptionsState()) {
    fetchPendingSubscriptions();
  }

  Future<void> fetchPendingSubscriptions() async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repository.getPendingSubscriptions();
    
    if (!mounted) return;

    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (subscriptions) => state = state.copyWith(isLoading: false, pendingSubscriptions: subscriptions),
    );
  }

  Future<bool> activateSubscription(String subscriptionId) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repository.activateSubscription(subscriptionId);

    if (!mounted) return false;

    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        // Remove from pending list
        final updatedList = state.pendingSubscriptions.where((s) => s.id != subscriptionId).toList();
        state = state.copyWith(isLoading: false, pendingSubscriptions: updatedList);
        return true;
      },
    );
  }

  Future<bool> rejectSubscription(String subscriptionId) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repository.rejectSubscription(subscriptionId);

    if (!mounted) return false;

    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        // Remove from pending list
        final updatedList = state.pendingSubscriptions.where((s) => s.id != subscriptionId).toList();
        state = state.copyWith(isLoading: false, pendingSubscriptions: updatedList);
        return true;
      },
    );
  }
}

final adminSubscriptionsControllerProvider = StateNotifierProvider.autoDispose<AdminSubscriptionsController, AdminSubscriptionsState>((ref) {
  final repository = ref.read(subscriptionsRepositoryProvider);
  return AdminSubscriptionsController(repository);
});
