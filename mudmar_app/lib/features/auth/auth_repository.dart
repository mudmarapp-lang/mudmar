import '../../l10n/localization.dart';
import 'auth_api.dart';
import 'auth_models.dart';
import 'auth_session_store.dart';

class AuthRepository {
  AuthRepository({
    required this.api,
    required this.store,
    required this.localizations,
  });

  final AuthApi api;
  final AuthSessionStore store;
  final AppLocalizations Function() localizations;

  Future<AuthSession?> restoreSession() async {
    final token = await store.readToken();
    if (token == null) return null;
    final session = await api.validateToken(token);
    if (session == null) await store.clear();
    return session;
  }

  Future<({Map<String, dynamic> data, AuthSession? session})> request(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final data = await api.request(path, body);
      AuthSession? session;
      if (data['token'] case final String token) {
        final user = data['user'] as Map<String, dynamic>;
        await store.saveToken(token);
        session = AuthSession(
          token,
          user['name'] as String,
          user['email'] as String? ?? '',
        );
      }
      return (data: data, session: session);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw AuthFailure(localizations().unableToConnectCheckYourConnectionAnd);
    }
  }

  Future<void> clearSession() => store.clear();

  Future<void> logout(String? token) async {
    if (token != null) await api.logout(token);
    await store.clear();
  }
}
