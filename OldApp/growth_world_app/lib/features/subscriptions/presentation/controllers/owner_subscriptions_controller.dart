import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/subscription_entity.dart';
import '../../domain/repositories/i_subscriptions_repository.dart';
import 'subscriptions_controller.dart';

class OwnerSubscriptionsState {
  final bool isLoading;
  final String? error;
  final List<SubscriptionEntity> pendingSubscriptions;

  const OwnerSubscriptionsState({
    this.isLoading = false,
    this.error,
    this.pendingSubscriptions = const [],
  });

  OwnerSubscriptionsState copyWith({
    bool? isLoading,
    String? error,
    List<SubscriptionEntity>? pendingSubscriptions,
  }) {
    return OwnerSubscriptionsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      pendingSubscriptions: pendingSubscriptions ?? this.pendingSubscriptions,
    );
  }
}

class OwnerSubscriptionsController extends StateNotifier<OwnerSubscriptionsState> {
  final ISubscriptionsRepository _repository;

  OwnerSubscriptionsController(this._repository) : super(const OwnerSubscriptionsState()) {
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

  Future<Map<String, dynamic>?> verifyAccessCode(String accessCode) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repository.verifyAccessCode(accessCode: accessCode);

    if (!mounted) return null;

    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return null;
      },
      (data) {
        state = state.copyWith(isLoading: false);
        return data;
      },
    );
  }
}

final ownerSubscriptionsControllerProvider = StateNotifierProvider.autoDispose<OwnerSubscriptionsController, OwnerSubscriptionsState>((ref) {
  final repository = ref.read(subscriptionsRepositoryProvider);
  return OwnerSubscriptionsController(repository);
});
