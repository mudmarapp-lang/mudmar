import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/core/usecases/usecase.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../core/storage/secure_storage.dart';
import 'providers.dart';

class AuthState {
  final bool isLoading;
  final UserEntity? user;
  final String? error;
  const AuthState({this.isLoading = false, this.user, this.error});

  bool get isAuthenticated => user != null;
}

// Provides the current authenticated user's state
final authStateProvider = StateNotifierProvider<AuthStateNotifier, AuthState>((
  ref,
) {
  return AuthStateNotifier(ref);
});

class AuthStateNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthStateNotifier(this._ref) : super(const AuthState(isLoading: true)) {
    _initialize();
  }

  Future<void> _initialize() async {
    final token = await SecureStorage.getAccessToken();
    if (token == null) {
      state = const AuthState(
        isLoading: false,
        user: null,
        error: 'No token found',
      );
      return;
    }

    final getMeUseCase = _ref.read(getMeUseCaseProvider);
    final result = await getMeUseCase(const NoParams());

    result.fold(
      (failure) {
        print('[AuthStateNotifier] _initialize failed: ${failure.message}');
        state = AuthState(isLoading: false, user: null, error: failure.message);
      },
      (user) {
        print('[AuthStateNotifier] _initialize success: ${user.email}');
        state = AuthState(isLoading: false, user: user, error: null);
      },
    );
  }

  void setUser(UserEntity user) {
    state = AuthState(isLoading: false, user: user, error: null);
  }

  Future<void> logout() async {
    await SecureStorage.clearAll();
    state = const AuthState(isLoading: false, user: null, error: 'Logged out');
  }

  void clearUser() {
    state = const AuthState(
      isLoading: false,
      user: null,
      error: 'User cleared',
    );
  }
}
