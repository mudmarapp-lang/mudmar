import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../l10n/localization.dart';
import 'auth_models.dart';

/// Authentication transport; localization is read at request/error time.
class AuthApi {
  AuthApi({
    required this.client,
    required this.baseUrl,
    required this.localizations,
    required this.languageCode,
  });

  final http.Client client;
  final String baseUrl;
  final AppLocalizations Function() localizations;
  final String Function() languageCode;

  Future<AuthSession?> validateToken(String token) async {
    final response = await client
        .get(
          Uri.parse('$baseUrl/me'),
          headers: {
            'Accept': 'application/json',
            'Accept-Language': languageCode(),
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 401 || response.statusCode == 403) {
      return null;
    }
    if (response.statusCode != 200) {
      throw AuthFailure(localizations().unableToVerifyYourAccountPleaseTry);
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
      final response = await client
          .post(
            Uri.parse('$baseUrl/$path'),
            headers: {
              'Accept': 'application/json',
              'Accept-Language': languageCode(),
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
                  ? localizations().tooManyRequestsWaitAMomentAnd
                  : data['message'] as String? ??
                        localizations().unableToCompleteTheRequest),
        );
      }
      return data;
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw AuthFailure(localizations().unableToConnectCheckYourConnectionAnd);
    }
  }

  Future<void> logout(String token) async {
    final response = await client
        .post(
          Uri.parse('$baseUrl/logout'),
          headers: {
            'Accept': 'application/json',
            'Accept-Language': languageCode(),
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 204 && response.statusCode != 401) {
      throw AuthFailure(localizations().unableToSignOutPleaseTryAgain);
    }
  }
}
