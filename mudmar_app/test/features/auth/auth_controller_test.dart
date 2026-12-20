import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/l10n/localization.dart';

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

  for (final status in [204, 401, 500]) {
    test(
      'logout status $status preserves or clears credentials correctly',
      () async {
        SharedPreferences.setMockInitialValues({
          'customer_auth_token': 'saved-token',
        });
        final container = ProviderContainer(
          overrides: [
            authClientProvider.overrideWithValue(
              MockClient((request) async {
                if (request.url.path.endsWith('/me')) {
                  return http.Response('{"name":"Customer"}', 200);
                }
                expect(request.method, 'POST');
                expect(request.url.path, endsWith('/logout'));
                expect(request.headers['Authorization'], 'Bearer saved-token');
                return http.Response('', status);
              }),
            ),
          ],
        );
        addTearDown(container.dispose);
        await container.read(authProvider.future);
        final logout = container.read(authProvider.notifier).logout();
        if (status == 500) {
          await expectLater(logout, throwsA(isA<AuthFailure>()));
          expect(container.read(authProvider).value?.token, 'saved-token');
        } else {
          await logout;
          expect(container.read(authProvider).value, isNull);
        }
        expect(
          (await SharedPreferences.getInstance()).getString(
            'customer_auth_token',
          ),
          status == 500 ? 'saved-token' : null,
        );
      },
    );
  }

  test('local session clearing does not call the API', () async {
    SharedPreferences.setMockInitialValues({
      'customer_auth_token': 'saved-token',
    });
    var calls = 0;
    final container = ProviderContainer(
      overrides: [
        authClientProvider.overrideWithValue(
          MockClient((_) async {
            calls++;
            return http.Response('{"name":"Customer"}', 200);
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.future);
    await container.read(authProvider.notifier).clearSession();
    expect(calls, 1);
    expect(container.read(authProvider).value, isNull);
    expect(
      (await SharedPreferences.getInstance()).getString('customer_auth_token'),
      isNull,
    );
  });

  test(
    'requests use the current locale and preserve challenge responses',
    () async {
      final languages = <String?>[];
      final container = ProviderContainer(
        overrides: [
          authClientProvider.overrideWithValue(
            MockClient((request) async {
              languages.add(request.headers['Accept-Language']);
              expect(jsonDecode(request.body), {'phone': '0512345678'});
              return http.Response(
                '{"verification_required":true,"challenge":"pending"}',
                200,
              );
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      final controller = container.read(authProvider.notifier);
      await controller.request('login', {'phone': '0512345678'});
      await container.read(localeProvider.notifier).setLanguage('en');
      final response = await controller.request('login', {
        'phone': '0512345678',
      });
      expect(languages, ['ar', 'en']);
      expect(response['challenge'], 'pending');
      expect(container.read(authProvider).value, isNull);
      expect(
        (await SharedPreferences.getInstance()).getString(
          'customer_auth_token',
        ),
        isNull,
      );
    },
  );
}
