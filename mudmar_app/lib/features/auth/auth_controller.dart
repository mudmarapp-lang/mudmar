import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/network/api_config.dart';
import '../../l10n/localization.dart';
import 'auth_api.dart';
import 'auth_models.dart';
import 'auth_repository.dart';
import 'auth_session_store.dart';

export 'auth_models.dart';

final authClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
final authProvider = AsyncNotifierProvider<AuthController, AuthSession?>(
  AuthController.new,
  retry: (count, error) => null,
);

final authSessionStoreProvider = Provider<AuthSessionStore>(
  (ref) => AuthSessionStore(),
);
final authApiProvider = Provider<AuthApi>(
  (ref) => AuthApi(
    client: ref.watch(authClientProvider),
    baseUrl: ApiConfig.baseUrl,
    localizations: () => ref.read(appLocalizationsProvider),
    languageCode: () => ref.read(localeProvider).languageCode,
  ),
);
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    api: ref.watch(authApiProvider),
    store: ref.watch(authSessionStoreProvider),
    localizations: () => ref.read(appLocalizationsProvider),
  ),
);

class AuthController extends AsyncNotifier<AuthSession?> {
  @override
  Future<AuthSession?> build() =>
      ref.read(authRepositoryProvider).restoreSession();

  Future<Map<String, dynamic>> request(
    String path,
    Map<String, dynamic> body,
  ) async {
    final result = await ref.read(authRepositoryProvider).request(path, body);
    if (result.session != null) state = AsyncData(result.session);
    return result.data;
  }

  void updateIdentity(String name, {String? email}) {
    final session = state.value;
    if (session != null) {
      state = AsyncData(
        AuthSession(session.token, name, email ?? session.email),
      );
    }
  }

  Future<void> clearSession() async {
    await ref.read(authRepositoryProvider).clearSession();
    state = const AsyncData(null);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout(state.value?.token);
    state = const AsyncData(null);
  }
}
