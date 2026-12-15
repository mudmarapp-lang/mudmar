import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_owner/core/network/api_client.dart';
import 'package:mudmar_owner/core/network/api_config.dart';
import 'package:mudmar_owner/core/security/token_store.dart';

class MemoryTokens implements TokenStore {
  MemoryTokens([this.value]);
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String token) async {
    value = token;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

ApiClient testApi(
  Future<http.Response> Function(http.Request) handler,
  MemoryTokens tokens,
) => ApiClient(
  config: ApiConfig(
    environment: AppEnvironment.development,
    baseUrl: 'http://localhost:8000/api/v1',
  ),
  client: MockClient(handler),
  tokens: tokens,
  languageCode: () => 'ar',
);

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, Object?> envelope(
  List<Object> data, {
  int page = 1,
  int last = 1,
  int total = 1,
}) => {
  'data': data,
  'current_page': page,
  'last_page': last,
  'per_page': 25,
  'total': total,
};
