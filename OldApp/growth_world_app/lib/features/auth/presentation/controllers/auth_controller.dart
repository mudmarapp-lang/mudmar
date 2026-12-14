import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/features/compare/presentation/controllers/compare_controller.dart';
import 'package:Mudmar_app/features/favorites/presentation/controllers/favorites_controller.dart';
import 'package:Mudmar_app/features/owner_dashboard/presentation/controllers/add_listing_form_provider.dart';
import 'package:Mudmar_app/features/owner_dashboard/presentation/controllers/owner_dashboard_controller.dart';
import 'package:Mudmar_app/features/subscriptions/presentation/controllers/subscriptions_controller.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/di/providers.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';
import '../../domain/usecases/resend_otp_usecase.dart';
import '../../domain/usecases/set_account_type_usecase.dart';
import '../../domain/usecases/get_me_usecase.dart';
import '../../../../core/di/auth_state_provider.dart';
import '../../../../core/usecases/usecase.dart';

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>((ref) {
      return AuthController(
        ref: ref,
        loginUseCase: ref.watch(loginUseCaseProvider),
        registerUseCase: ref.watch(registerUseCaseProvider),
        verifyOtpUseCase: ref.watch(verifyOtpUseCaseProvider),
        resendOtpUseCase: ref.watch(resendOtpUseCaseProvider),
        setAccountTypeUseCase: ref.watch(setAccountTypeUseCaseProvider),
      );
    });

class AuthController extends StateNotifier<AsyncValue<void>> {
  final Ref ref;
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final VerifyOtpUseCase verifyOtpUseCase;
  final ResendOtpUseCase resendOtpUseCase;
  final SetAccountTypeUseCase setAccountTypeUseCase;

  AuthController({
    required this.ref,
    required this.loginUseCase,
    required this.registerUseCase,
    required this.verifyOtpUseCase,
    required this.resendOtpUseCase,
    required this.setAccountTypeUseCase,
  }) : super(const AsyncValue.data(null));

  Future<void> logout() async {
    state = const AsyncValue.loading();
    // Hit backend to invalidate cookies if possible
    try {
      final remoteSource = ref.read(authRemoteDataSourceProvider);
      await remoteSource.logout();
    } catch (_) {}

    // Invalidate user-specific state caches
    ref.invalidate(favoritesControllerProvider);
    ref.invalidate(compareControllerProvider);
    ref.invalidate(ownerDashboardControllerProvider);
    ref.invalidate(addListingFormProvider);
    ref.invalidate(subscriptionsControllerProvider);

    // Clear local storage and state
    await ref.read(authStateProvider.notifier).logout();
    state = const AsyncValue.data(null);
  }

  Future<bool> login(String email, String password) async {
    state = const AsyncValue.loading();
    final result = await loginUseCase(
      LoginParams(email: email, password: password),
    );

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (token) async {
        await SecureStorage.saveToken(token);

        final getMeUseCase = ref.read(getMeUseCaseProvider);
        final userResult = await getMeUseCase(const NoParams());
        userResult.fold(
          (f) => null,
          (user) => ref.read(authStateProvider.notifier).setUser(user),
        );

        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> registerUser(Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    final result = await registerUseCase(RegisterParams(data: data));

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (_) {
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> verifyOtp(String email, String otp) async {
    state = const AsyncValue.loading();
    final result = await verifyOtpUseCase(
      VerifyOtpParams(email: email, otp: otp),
    );

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (token) async {
        await SecureStorage.saveToken(token);

        final getMeUseCase = ref.read(getMeUseCaseProvider);
        final userResult = await getMeUseCase(const NoParams());
        userResult.fold(
          (f) => null,
          (user) => ref.read(authStateProvider.notifier).setUser(user),
        );

        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> resendOtp(String email) async {
    state = const AsyncValue.loading();
    final result = await resendOtpUseCase(email);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (_) {
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> setAccountType(String role) async {
    state = const AsyncValue.loading();
    final result = await setAccountTypeUseCase(role);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (token) async {
        if (token.isNotEmpty) {
          await SecureStorage.saveToken(token);
        }
        final getMeUseCase = ref.read(getMeUseCaseProvider);
        final userResult = await getMeUseCase(const NoParams());
        userResult.fold(
          (f) => null,
          (user) => ref.read(authStateProvider.notifier).setUser(user),
        );
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    final updateProfileUseCase = ref.read(updateProfileUseCaseProvider);
    final result = await updateProfileUseCase(data);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (user) {
        ref.read(authStateProvider.notifier).setUser(user);
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> updatePreferences(Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    final updatePreferencesUseCase = ref.read(updatePreferencesUseCaseProvider);
    final result = await updatePreferencesUseCase(data);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (user) {
        ref.read(authStateProvider.notifier).setUser(user);
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> changePassword(Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    final changePasswordUseCase = ref.read(changePasswordUseCaseProvider);
    final result = await changePasswordUseCase(data);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (_) {
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }
}
