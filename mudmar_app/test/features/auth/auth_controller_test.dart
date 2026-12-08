import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('restores a session only after validating its saved token', () async {
    SharedPreferences.setMockInitialValues({
      'customer_auth_token': 'saved-token',
    });
    final container = ProviderContainer(
      overrides: [
        authClientProvider.overrideWithValue(
          MockClient((request) async {
            expect(request.url.path, endsWith('/me'));
            expect(request.headers['Authorization'], 'Bearer saved-token');
            return http.Response(
              jsonEncode({'name': 'أحمد', 'email': 'customer@example.com'}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect((await container.read(authProvider.future))?.name, 'أحمد');
  });

  test('clears expired tokens and treats the customer as a guest', () async {
    SharedPreferences.setMockInitialValues({
      'customer_auth_token': 'expired-token',
    });
    final container = ProviderContainer(
      overrides: [
        authClientProvider.overrideWithValue(
          MockClient((_) async => http.Response('{}', 401)),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(authProvider.future), isNull);
    expect(
      (await SharedPreferences.getInstance()).getString('customer_auth_token'),
      isNull,
    );
  });

  test('connection failure preserves saved credentials for retry', () async {
    SharedPreferences.setMockInitialValues({
      'customer_auth_token': 'saved-token',
    });
    final container = ProviderContainer(
      overrides: [
        authClientProvider.overrideWithValue(
          MockClient((_) async => throw http.ClientException('offline')),
        ),
      ],
    );
    addTearDown(container.dispose);
    await expectLater(
      container.read(authProvider.future),
      throwsA(isA<http.ClientException>()),
    );
    expect(
      (await SharedPreferences.getInstance()).getString('customer_auth_token'),
      'saved-token',
    );
  });

  test(
    'validation failures expose the backend message without authenticating',
    () async {
      final container = ProviderContainer(
        overrides: [
          authClientProvider.overrideWithValue(
            MockClient(
              (_) async => http.Response(
                jsonEncode({
                  'errors': {
                    'code': ['رمز التحقق غير صحيح.'],
                  },
                }),
                422,
                headers: {'content-type': 'application/json; charset=utf-8'},
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      await expectLater(
        container.read(authProvider.notifier).request('verify-email', {
          'code': '000000',
        }),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            'رمز التحقق غير صحيح.',
          ),
        ),
      );
      expect(container.read(authProvider).value, isNull);
    },
  );
}
