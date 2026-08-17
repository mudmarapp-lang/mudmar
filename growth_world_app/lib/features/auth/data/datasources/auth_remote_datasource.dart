import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/storage/secure_storage.dart';
import '../models/user_model.dart';

class AuthRemoteDataSource {
  final DioClient _dioClient;

  AuthRemoteDataSource(this._dioClient);

  /// Extracts a named cookie value from a `set-cookie` header list.
  String? _extractCookie(Response response, String cookieName) {
    final setCookieHeaders = response.headers['set-cookie'];
    if (setCookieHeaders == null) return null;
    for (final cookie in setCookieHeaders) {
      if (cookie.startsWith('$cookieName=')) {
        return cookie.split(';').first.substring('$cookieName='.length);
      }
    }
    return null;
  }

  Future<String> _saveTokensFromResponse(Response response) async {
    // 1. Try to read from JSON body (Added for Flutter Web compatibility)
    String? accessToken = response.data['accessToken'];
    String? refreshToken = response.data['refreshToken'];

    // 2. Fallback to cookies (For Mobile / Backward compatibility)
    accessToken ??= _extractCookie(response, 'gw_access_token');
    refreshToken ??= _extractCookie(response, 'gw_refresh_token');

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found in response');
    }

    await SecureStorage.saveAccessToken(accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await SecureStorage.saveRefreshToken(refreshToken);
    }

    return accessToken;
  }

  Future<void> logout() async {
    try {
      await _dioClient.dio.post(
        ApiEndpoints.login.replaceAll('/login', '/logout'),
      );
    } catch (_) {
      // Ignore errors on logout
    }
  }

  Future<String> login(String email, String password) async {
    final response = await _dioClient.dio.post(
      ApiEndpoints.login,
      data: {'email': email, 'password': password},
    );
    return await _saveTokensFromResponse(response);
  }

  Future<void> register(Map<String, dynamic> data) async {
    await _dioClient.dio.post(ApiEndpoints.register, data: data);
  }

  Future<String> verifyEmail(String email, String otp) async {
    final response = await _dioClient.dio.post(
      ApiEndpoints.verifyEmail,
      data: {'email': email, 'code': otp},
    );
    return await _saveTokensFromResponse(response);
  }

  Future<void> resendVerification(String email) async {
    await _dioClient.dio.post(
      ApiEndpoints.resendVerification,
      data: {'email': email},
    );
  }

  Future<String> updateAccountType(String role) async {
    final response = await _dioClient.dio.patch(
      ApiEndpoints.accountType,
      data: {'role': role},
    );
    String? accessToken = response.data['accessToken'];
    accessToken ??= _extractCookie(response, 'gw_access_token');
    if (accessToken != null && accessToken.isNotEmpty) {
      await SecureStorage.saveAccessToken(accessToken);
    }

    String? refreshToken = response.data['refreshToken'];
    refreshToken ??= _extractCookie(response, 'gw_refresh_token');
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await SecureStorage.saveRefreshToken(refreshToken);
    }
    return accessToken ?? '';
  }

  Future<String> refreshAccessToken() async {
    final refreshToken = await SecureStorage.getRefreshToken();
    if (refreshToken == null) {
      throw Exception('No refresh token available');
    }
    // Send refreshToken as a cookie header so the backend can validate it
    final response = await _dioClient.dio.post(
      ApiEndpoints.refresh,
      options: Options(headers: {'Cookie': 'gw_refresh_token=$refreshToken'}),
    );
    return await _saveTokensFromResponse(response);
  }

  Future<UserModel> getMe() async {
    final response = await _dioClient.dio.get(ApiEndpoints.me);
    return UserModel.fromJson(response.data['user']);
  }

  Future<UserModel> updateProfile(Map<String, dynamic> data) async {
    final response = await _dioClient.dio.patch(
      ApiEndpoints.usersMe,
      data: data,
    );
    return UserModel.fromJson(response.data['user']);
  }

  Future<UserModel> patchUserPreferences(Map<String, dynamic> data) async {
    final response = await _dioClient.dio.patch(
      ApiEndpoints.userPreferences,
      data: data,
    );
    return UserModel.fromJson(response.data['user']);
  }

  Future<void> changePassword(Map<String, dynamic> data) async {
    await _dioClient.dio.post(
      ApiEndpoints.changePassword,
      data: data,
    );
  }
}
