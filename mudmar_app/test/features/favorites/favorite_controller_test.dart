import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/favorites/favorite_controller.dart';
import '../../support/auth_fixture.dart';

class TestAuthController extends SignedInAuthController {
  void signOut() => state = const AsyncData(null);
}

void main() {
  ProviderContainer container(http.Client client) {
    final result = ProviderContainer(
      overrides: [
        authProvider.overrideWith(TestAuthController.new),
        authClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(result.dispose);
    return result;
  }

  test('restores saved hearts in a fresh app container', () async {
    final client = favoriteTestClient();
    final first = container(client);
    expect(await first.read(favoriteProvider('1').future), isFalse);
    await first.read(favoriteProvider('1').notifier).toggle();
    final restarted = container(client);
    expect(await restarted.read(favoriteProvider('1').future), isTrue);
    await restarted.read(favoriteProvider('1').notifier).toggle();
    final third = container(client);
    expect(await third.read(favoriteProvider('1').future), isFalse);
  });

  test('failed save preserves confirmed state and allows retry', () async {
    var fail = true;
    final app = container(
      MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer test-token');
        if (request.method == 'GET') {
          return http.Response('{"favorited":false}', 200);
        }
        return http.Response('{"favorited":true}', fail ? 500 : 200);
      }),
    );
    final provider = favoriteProvider('1');
    await app.read(provider.future);
    await expectLater(
      app.read(provider.notifier).toggle(),
      throwsA(isA<AuthFailure>()),
    );
    expect(app.read(provider).value, isFalse);
    fail = false;
    await app.read(provider.notifier).toggle();
    expect(app.read(provider).value, isTrue);
  });

  test('waits for saved status and suppresses duplicate taps', () async {
    final status = Completer<http.Response>();
    final methods = <String>[];
    final app = container(
      MockClient((request) async {
        methods.add(request.method);
        return request.method == 'GET' ? status.future : http.Response('', 204);
      }),
    );
    final provider = favoriteProvider('1');
    final controller = app.read(provider.notifier);
    final saving = controller.toggle();
    await controller.toggle();
    status.complete(http.Response(jsonEncode({'favorited': true}), 200));
    await saving;
    expect(methods, ['GET', 'DELETE']);
    expect(app.read(provider).value, isFalse);
  });

  test('logout clears hearts and prevents saving without a session', () async {
    final app = container(favoriteTestClient());
    final provider = favoriteProvider('1');
    await app.read(provider.future);
    await app.read(provider.notifier).toggle();
    (app.read(authProvider.notifier) as TestAuthController).signOut();
    await app.pump();
    expect(await app.read(provider.future), isFalse);
    await expectLater(
      app.read(provider.notifier).toggle(),
      throwsA(isA<AuthFailure>()),
    );
  });
}
