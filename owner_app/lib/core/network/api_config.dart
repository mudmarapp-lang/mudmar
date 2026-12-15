import 'package:flutter/foundation.dart';

enum AppEnvironment { development, staging, production }

class ApiConfig {
  ApiConfig({required this.environment, required String baseUrl}) {
    final uri = Uri.parse(baseUrl);
    if (!uri.hasAuthority ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !uri.path.replaceFirst(RegExp(r'/$'), '').endsWith('/api/v1')) {
      throw ArgumentError(
        'API_BASE_URL must be an HTTP(S) API v1 origin/path.',
      );
    }
    if ((environment != AppEnvironment.development || kReleaseMode) &&
        uri.scheme != 'https') {
      throw ArgumentError('HTTPS is required outside debug development.');
    }
    baseUri = Uri.parse('${uri.toString().replaceFirst(RegExp(r'/$'), '')}/');
  }
  factory ApiConfig.fromEnvironment() {
    const name = String.fromEnvironment('APP_ENV', defaultValue: 'development');
    final environment = AppEnvironment.values.byName(name);
    const supplied = String.fromEnvironment('API_BASE_URL');
    if (environment == AppEnvironment.staging && supplied.isEmpty) {
      throw ArgumentError('Staging requires API_BASE_URL.');
    }
    return ApiConfig(
      environment: environment,
      baseUrl: supplied.isNotEmpty
          ? supplied
          : environment == AppEnvironment.production
          ? 'https://api.mudmar.com/api/v1'
          : 'http://127.0.0.1:8000/api/v1',
    );
  }
  final AppEnvironment environment;
  late final Uri baseUri;
  Uri endpoint(String path, [Map<String, String> query = const {}]) {
    // Reconstruct pagination locally: never send a bearer token to a supplied URL.
    final relative = Uri.parse(path);
    if (path.startsWith('/') ||
        path.contains('..') ||
        path.contains('\\') ||
        path.contains('%') ||
        relative.hasScheme ||
        relative.hasQuery ||
        relative.hasFragment) {
      throw ArgumentError(
        'Use a relative API path and separate query parameters.',
      );
    }
    return baseUri
        .resolve(path)
        .replace(queryParameters: query.isEmpty ? null : query);
  }
}
