import '../../l10n/localization.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_config.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthSession {
  const AuthSession(this.token, this.name, this.email);
  final String token, name, email;
}

final authClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
final authProvider = AsyncNotifierProvider<AuthController, AuthSession?>(
  AuthController.new,
  retry: (count, error) => null,
);

class AuthController extends AsyncNotifier<AuthSession?> {
  static const _tokenKey = 'customer_auth_token';

  @override
  Future<AuthSession?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null) return null;
    final response = await ref
        .read(authClientProvider)
        .get(
          Uri.parse('${ApiConfig.baseUrl}/me'),
          headers: {
            'Accept': 'application/json',
            'Accept-Language': ref.read(localeProvider).languageCode,
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 401 || response.statusCode == 403) {
      await prefs.remove(_tokenKey);
      return null;
    }
    if (response.statusCode != 200) {
      throw AuthFailure(
        ref.read(appLocalizationsProvider).unableToVerifyYourAccountPleaseTry,
      );
    }
    final user =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AuthSession(
      token,
      user['name'] as String,
      user['email'] as String? ?? '',
    );
  }

  Future<Map<String, dynamic>> request(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await ref
          .read(authClientProvider)
          .post(
            Uri.parse('${ApiConfig.baseUrl}/$path'),
            headers: {
              'Accept': 'application/json',
              'Accept-Language': ref.read(localeProvider).languageCode,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode >= 400) {
        final errors = data['errors'] as Map<String, dynamic>?;
        throw AuthFailure(
          errors?.values.firstOrNull?.first as String? ??
              (response.statusCode == 429
                  ? ref
                        .read(appLocalizationsProvider)
                        .tooManyRequestsWaitAMomentAnd
                  : data['message'] as String? ??
                        ref
                            .read(appLocalizationsProvider)
                            .unableToCompleteTheRequest),
        );
      }
      if (data['token'] case final String token) {
        final user = data['user'] as Map<String, dynamic>;
        await (await SharedPreferences.getInstance()).setString(
          _tokenKey,
          token,
        );
        state = AsyncData(
          AuthSession(
            token,
            user['name'] as String,
            user['email'] as String? ?? '',
          ),
        );
      }
      return data;
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw AuthFailure(
        ref
            .read(appLocalizationsProvider)
            .unableToConnectCheckYourConnectionAnd,
      );
    }
  }

  void updateIdentity(String name) {
    final session = state.value;
    if (session != null) {
      state = AsyncData(AuthSession(session.token, name, session.email));
    }
  }

  Future<void> clearSession() async {
    await (await SharedPreferences.getInstance()).remove(_tokenKey);
    state = const AsyncData(null);
  }

  Future<void> logout() async {
    final token = state.value?.token;
    if (token != null) {
      final response = await ref
          .read(authClientProvider)
          .post(
            Uri.parse('${ApiConfig.baseUrl}/logout'),
            headers: {
              'Accept': 'application/json',
              'Accept-Language': ref.read(localeProvider).languageCode,
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 204 && response.statusCode != 401) {
        throw AuthFailure(
          ref.read(appLocalizationsProvider).unableToSignOutPleaseTryAgain,
        );
      }
    }
    await (await SharedPreferences.getInstance()).remove(_tokenKey);
    state = const AsyncData(null);
  }
}
