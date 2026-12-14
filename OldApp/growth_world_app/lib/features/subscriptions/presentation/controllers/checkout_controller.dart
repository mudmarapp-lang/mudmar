import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/entities/subscription_entity.dart';
import '../../domain/repositories/i_subscriptions_repository.dart';
import 'subscriptions_controller.dart';

class CheckoutState {
  final bool isLoading;
  final String? error;
  final SubscriptionEntity? result;

  const CheckoutState({
    this.isLoading = false,
    this.error,
    this.result,
  });

  CheckoutState copyWith({
    bool? isLoading,
    String? error,
    SubscriptionEntity? result,
  }) {
    return CheckoutState(
      isLoading: isLoading ?? this.isLoading,
      error: error, // Don't persist error on copy unless explicitly passed
      result: result ?? this.result,
    );
  }
}

class CheckoutController extends StateNotifier<CheckoutState> {
  final ISubscriptionsRepository _repository;

  CheckoutController(this._repository) : super(const CheckoutState());

  Future<bool> createSubscription({
    required String listingSlug,
    required String packageId,
    required String paymentMethod,
    String? notes,
    required String? whatsappNumber,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repository.createSubscription(
      listingSlug: listingSlug,
      packageId: packageId,
      paymentMethod: paymentMethod,
      notes: notes,
    );

    if (!mounted) return false;

    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (subscription) async {
        state = state.copyWith(isLoading: false, result: subscription);
        
        if (paymentMethod == 'whatsapp' && whatsappNumber != null) {
          final packageName = subscription.packageSnapshot['name']['ar'] ?? 'باقة';
          final message = 'مرحباً، أريد تأكيد اشتراكي في باقة $packageName.\n'
              'رقم الطلب: ${subscription.accessCode}';
          
          final url = Uri.parse('whatsapp://send?phone=$whatsappNumber&text=${Uri.encodeComponent(message)}');
          
          if (await canLaunchUrl(url)) {
            await launchUrl(url);
          } else {
            // Fallback to web link if app not installed
            final webUrl = Uri.parse('https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}');
            if (await canLaunchUrl(webUrl)) {
              await launchUrl(webUrl, mode: LaunchMode.externalApplication);
            }
          }
        }
        
        return true;
      },
    );
  }
}

final checkoutControllerProvider = StateNotifierProvider.autoDispose<CheckoutController, CheckoutState>((ref) {
  final repository = ref.read(subscriptionsRepositoryProvider);
  return CheckoutController(repository);
});
