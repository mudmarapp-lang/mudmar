import 'package:shared_preferences/shared_preferences.dart';

/// Persists the same customer token used by existing installations.
class AuthSessionStore {
  static const _tokenKey = 'customer_auth_token';

  Future<String?> readToken() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  Future<void> saveToken(String token) async {
    await (await SharedPreferences.getInstance()).setString(_tokenKey, token);
  }

  Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(_tokenKey);
  }
}
