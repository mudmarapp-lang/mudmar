import 'dart:developer';
import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../storage/secure_storage.dart';

/// Attaches the saved access token to every outgoing request and
/// automatically retries with a refreshed token on 401 responses.
class AuthInterceptor extends Interceptor {
  /// A separate Dio instance used ONLY for refresh calls to avoid infinite loops.
  final Dio _refreshDio;

  /// Guards against parallel refresh attempts.
  bool _isRefreshing = false;
  final List<Function(String)> _pendingRetries = [];

  AuthInterceptor()
    : _refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiEndpoints.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );

  // ── Request: attach access token ─────────────────────────────────────────

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip attaching Authorization for the refresh endpoint itself.
    if (options.path == ApiEndpoints.refresh) {
      return handler.next(options);
    }

    final token = await SecureStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }

  // ── Response: pass through ───────────────────────────────────────────────

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    handler.next(response);
  }

  // ── Error: refresh on 401 then retry ─────────────────────────────────────

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final requestPath = err.requestOptions.path;

    // Only handle 401s that are NOT from the refresh endpoint.
    if (statusCode != 401 || requestPath == ApiEndpoints.refresh) {
      return handler.next(err);
    }

    log(
      '[AuthInterceptor] 401 received on $requestPath – attempting token refresh',
    );

    if (_isRefreshing) {
      // Queue this request until refresh completes.
      _pendingRetries.add((newToken) async {
        final retried = await _retry(err.requestOptions, newToken);
        handler.resolve(retried);
      });
      return;
    }

    _isRefreshing = true;

    try {
      final newAccessToken = await _doRefresh();
      log('[AuthInterceptor] Token refreshed successfully');

      // Flush queued retries.
      for (final retry in _pendingRetries) {
        retry(newAccessToken);
      }
      _pendingRetries.clear();

      try {
        // Retry the original request with the new token.
        final retried = await _retry(err.requestOptions, newAccessToken);
        handler.resolve(retried);
      } on DioException catch (retryErr) {
        handler.next(retryErr);
      } catch (retryErr) {
        handler.next(err);
      }
    } catch (e) {
      log('[AuthInterceptor] Token refresh failed: $e');
      // Clear stored tokens – user must log in again.
      await SecureStorage.clearAll();
      _pendingRetries.clear();
      handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<String> _doRefresh() async {
    final refreshToken = await SecureStorage.getRefreshToken();
    if (refreshToken == null) {
      throw Exception('No refresh token stored');
    }

    final response = await _refreshDio.post(
      ApiEndpoints.refresh,
      options: Options(headers: {'Cookie': 'gw_refresh_token=$refreshToken'}),
    );

    // Extract new access token from set-cookie header.
    String? newAccessToken;
    String? newRefreshToken;
    final cookies = response.headers['set-cookie'] ?? [];
    for (final cookie in cookies) {
      if (cookie.startsWith('gw_access_token=')) {
        newAccessToken = cookie
            .split(';')
            .first
            .substring('gw_access_token='.length);
      } else if (cookie.startsWith('gw_refresh_token=')) {
        newRefreshToken = cookie
            .split(';')
            .first
            .substring('gw_refresh_token='.length);
      }
    }

    if (newAccessToken == null) {
      throw Exception('New access token not found in refresh response');
    }

    await SecureStorage.saveAccessToken(newAccessToken);
    if (newRefreshToken != null) {
      await SecureStorage.saveRefreshToken(newRefreshToken);
    }

    return newAccessToken;
  }

  Future<Response> _retry(RequestOptions options, String token) {
    final retryOptions = Options(
      method: options.method,
      headers: {...options.headers, 'Authorization': 'Bearer $token'},
    );

    return _refreshDio.request<dynamic>(
      options.path,
      data: options.data,
      queryParameters: options.queryParameters,
      options: retryOptions,
    );
  }
}
