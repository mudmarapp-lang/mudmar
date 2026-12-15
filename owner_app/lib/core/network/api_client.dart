import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../security/token_store.dart';
import 'api_config.dart';

enum ApiFailureKind {
  network,
  unauthorized,
  forbidden,
  validation,
  rateLimited,
  server,
  invalidResponse,
}

class ApiFailure implements Exception {
  const ApiFailure(this.kind, {this.statusCode, this.fieldErrors = const {}});
  final ApiFailureKind kind;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
  // Diagnostics deliberately exclude URLs, headers, server text, and bodies.
  @override
  String toString() => 'ApiFailure(${kind.name}, status: $statusCode)';
}

class ApiClient {
  ApiClient({
    required this.config,
    required this.client,
    required this.tokens,
    required this.languageCode,
  });
  final ApiConfig config;
  final http.Client client;
  final TokenStore tokens;
  final String Function() languageCode;
  Future<void> Function(String expiredToken)? onUnauthorized;
  void Function(String path, String token)? onAccessFailure;

  Future<Object?> request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, Object?>? body,
    bool authenticated = true,
  }) async {
    final token = authenticated ? await tokens.read() : null;
    if (authenticated && token == null) {
      throw const ApiFailure(ApiFailureKind.unauthorized, statusCode: 401);
    }
    final request = http.Request(method, config.endpoint(path, query))
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Accept-Language': languageCode(),
        if (token != null) 'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json',
      });
    if (body != null) request.body = jsonEncode(body);
    return _send(request, path, token);
  }

  Future<Object?> upload(
    String path,
    Uint8List bytes,
    String filename, {
    required void Function(double) onProgress,
  }) async {
    if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw ArgumentError('Invalid image size.');
    }
    final token = await tokens.read();
    if (token == null) {
      throw const ApiFailure(ApiFailureKind.unauthorized, statusCode: 401);
    }
    final request = _ProgressRequest(config.endpoint(path), onProgress)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Accept-Language': languageCode(),
        'Authorization': 'Bearer $token',
      })
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );
    return _send(request, path, token, timeout: const Duration(seconds: 60));
  }

  Future<Object?> _send(
    http.BaseRequest request,
    String path,
    String? token, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    late http.Response response;
    try {
      response = await (() async {
        final streamed = await client.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(timeout);
    } on TimeoutException {
      throw const ApiFailure(ApiFailureKind.network);
    } on http.ClientException {
      throw const ApiFailure(ApiFailureKind.network);
    }
    if (response.statusCode == 401 && token != null) {
      await onUnauthorized?.call(token);
    }
    if ([403, 404].contains(response.statusCode) && token != null) {
      onAccessFailure?.call(path, token);
    }
    Object? data;
    try {
      if (response.bodyBytes.isNotEmpty) {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      }
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw const ApiFailure(ApiFailureKind.invalidResponse);
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final status = response.statusCode;
      final fields = <String, List<String>>{};
      if (status == 422 &&
          data is Map<String, dynamic> &&
          data['errors'] is Map) {
        for (final entry in (data['errors'] as Map).entries) {
          if (entry.value is List) {
            fields[entry.key.toString()] = List<String>.unmodifiable(
              (entry.value as List).whereType<String>(),
            );
          }
        }
      }
      throw ApiFailure(
        switch (status) {
          401 => ApiFailureKind.unauthorized,
          403 => ApiFailureKind.forbidden,
          422 => ApiFailureKind.validation,
          429 => ApiFailureKind.rateLimited,
          _ => ApiFailureKind.server,
        },
        statusCode: status,
        fieldErrors: Map.unmodifiable(fields),
      );
    }
    return data;
  }
}

class _ProgressRequest extends http.MultipartRequest {
  _ProgressRequest(Uri uri, this.onProgress) : super('POST', uri);
  final void Function(double) onProgress;
  @override
  http.ByteStream finalize() {
    final stream = super.finalize();
    final total = contentLength;
    var sent = 0;
    return http.ByteStream(
      stream.transform(
        StreamTransformer.fromHandlers(
          handleData: (data, sink) {
            sent += data.length;
            onProgress(total == 0 ? 0 : sent / total);
            sink.add(data);
          },
        ),
      ),
    );
  }
}
