import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';

class SignedInAuthController extends AuthController {
  @override
  Future<AuthSession?> build() async =>
      const AuthSession('test-token', 'أحمد', 'customer@example.com');
}

http.Client favoriteTestClient() {
  final saved = <String>{};
  return MockClient((request) async {
    final id = request.url.pathSegments.last;
    if (request.method == 'PUT') saved.add(id);
    if (request.method == 'DELETE') {
      saved.remove(id);
      return http.Response('', 204);
    }
    return http.Response(jsonEncode({'favorited': saved.contains(id)}), 200);
  });
}
