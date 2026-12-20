import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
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
  void switchAccount() => state = const AsyncData(
    AuthSession('other-token', 'Other', 'other@example.com'),
  );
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

  test('catalog restores saved hearts without per-place requests', () async {
    var saved = false;
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add('${request.method} ${request.url.path}');
      expect(request.headers['authorization'], 'Bearer test-token');
      if (request.method == 'PUT') {
        saved = true;
        return http.Response('{"favorited":true}', 200);
      }
      if (request.method == 'DELETE') {
        saved = false;
        return http.Response('', 204);
      }
      expect(request.url.path, '/api/v1/places');
      return http.Response(
        jsonEncode({
          'data': [
            {'id': 1, 'name': 'Gym', 'favorited': saved},
          ],
          'current_page': 1,
          'last_page': 1,
          'total': 1,
        }),
        200,
      );
    });
    Future<void> load(ProviderContainer app) async {
      await app.read(authProvider.future);
      final repo = ApiVenueRepository(
        client: client,
        baseUrl: 'http://localhost/api/v1',
        getToken: () async => (await app.read(authProvider.future))?.token,
        onFavorites: (token, values) =>
            app.read(catalogFavoritesProvider.notifier).merge(token, values),
      );
      await repo.searchPage(const VenueQuery());
    }

    final first = container(client);
    await load(first);
    expect(await first.read(favoriteProvider('1').future), isFalse);
    await first.read(favoriteProvider('1').notifier).toggle();
    final restarted = container(client);
    await load(restarted);
    expect(await restarted.read(favoriteProvider('1').future), isTrue);
    await restarted.read(favoriteProvider('1').notifier).toggle();
    final third = container(client);
    await load(third);
    expect(await third.read(favoriteProvider('1').future), isFalse);
    expect(paths, [
      'GET /api/v1/places',
      'PUT /api/v1/favorites/1',
      'GET /api/v1/places',
      'DELETE /api/v1/favorites/1',
      'GET /api/v1/places',
    ]);
  });

  for (final saved in [true, false]) {
    test(
      'heart flips before response and rolls back on error (saved=$saved)',
      () async {
        final response = Completer<http.Response>();
        final started = Completer<void>();
        final app = container(
          MockClient((request) async {
            started.complete();
            return response.future;
          }),
        );
        await app.read(authProvider.future);
        app.read(catalogFavoritesProvider.notifier).merge('test-token', {
          '1': saved,
        });
        final provider = favoriteProvider('1');
        await app.read(provider.future);
        final saving = app.read(provider.notifier).toggle();
        await started.future;
        expect(app.read(provider).value, !saved);
        expect(app.read(favoriteRevisionProvider), 0);
        response.complete(http.Response('', 500));
        await expectLater(saving, throwsA(isA<AuthFailure>()));
        expect(app.read(provider).value, saved);
        expect(app.read(favoriteRevisionProvider), 0);
      },
    );
  }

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

  for (final taps in [2, 3, 4]) {
    test('$taps rapid taps preview immediately and serialize writes', () async {
      final first = Completer<http.Response>();
      final started = Completer<void>();
      final methods = <String>[];
      final app = container(
        MockClient((request) async {
          methods.add(request.method);
          if (methods.length == 1) {
            started.complete();
            return first.future;
          }
          return http.Response('', 204);
        }),
      );
      await app.read(authProvider.future);
      app.read(catalogFavoritesProvider.notifier).merge('test-token', {
        '1': false,
      });
      final provider = favoriteProvider('1');
      await app.read(provider.future);
      final controller = app.read(provider.notifier);
      final saving = controller.toggle();
      await started.future;
      for (var count = 2; count <= taps; count++) {
        await controller.toggle();
        expect(app.read(provider).value, count.isOdd);
        expect(methods, ['PUT']);
      }
      first.complete(http.Response('{}', 200));
      await saving;
      await app.pump();
      expect(methods, ['PUT', if (taps.isEven) 'DELETE']);
      expect(app.read(provider).value, taps.isOdd);
      expect(app.read(catalogFavoritesProvider)['1'], taps.isOdd);
      expect(app.read(favoriteRevisionProvider), 1);
    });
  }

  test('failed final removal restores the successful add', () async {
    final first = Completer<http.Response>();
    final app = container(
      MockClient(
        (request) async =>
            request.method == 'PUT' ? first.future : http.Response('', 500),
      ),
    );
    await app.read(authProvider.future);
    app.read(catalogFavoritesProvider.notifier).merge('test-token', {
      '1': false,
    });
    final provider = favoriteProvider('1');
    await app.read(provider.future);
    final controller = app.read(provider.notifier);
    final saving = controller.toggle();
    await controller.toggle();
    first.complete(http.Response('{}', 200));
    await expectLater(saving, throwsA(isA<AuthFailure>()));
    expect(app.read(provider).value, isTrue);
    expect(app.read(catalogFavoritesProvider)['1'], isTrue);
  });

  test('last tap wins while the initial status is loading', () async {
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

  test(
    'account changes discard old catalog favorites and late responses',
    () async {
      final app = container(favoriteTestClient());
      await app.read(authProvider.future);
      app.read(catalogFavoritesProvider.notifier).merge('test-token', {
        '1': true,
      });
      expect(await app.read(favoriteProvider('1').future), isTrue);
      (app.read(authProvider.notifier) as TestAuthController).switchAccount();
      await app.pump();
      app.read(catalogFavoritesProvider.notifier).merge('test-token', {
        '1': true,
      });
      expect(await app.read(favoriteProvider('1').future), isFalse);
      app.read(catalogFavoritesProvider.notifier).merge('other-token', {
        '1': true,
      });
      expect(await app.read(favoriteProvider('1').future), isTrue);
    },
  );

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
