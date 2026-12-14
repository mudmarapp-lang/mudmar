import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage();

  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';

  // ---------- Access Token ----------
  static Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  static Future<String?> getAccessToken() async {
    String? token = await _storage.read(key: _accessTokenKey);
    // Backward compatibility: migrate legacy token if present
    if (token == null) {
      token = await _storage.read(key: 'auth_token');
      if (token != null) {
        await saveAccessToken(token);
        await _storage.delete(key: 'auth_token');
      }
    }
    return token;
  }

  static Future<void> deleteAccessToken() async {
    await _storage.delete(key: _accessTokenKey);
  }

  // ---------- Refresh Token ----------
  static Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  static Future<void> deleteRefreshToken() async {
    await _storage.delete(key: _refreshTokenKey);
  }

  // ---------- Legacy alias (keep old callers working) ----------
  static Future<void> saveToken(String token) => saveAccessToken(token);
  static Future<String?> getToken() => getAccessToken();
  static Future<void> deleteToken() async {
    await deleteAccessToken();
    await deleteRefreshToken();
  }

  // ---------- Clear all auth data ----------
  static Future<void> clearAll() async {
    await deleteAccessToken();
    await deleteRefreshToken();
  }
}
