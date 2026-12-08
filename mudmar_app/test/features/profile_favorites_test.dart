import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/discovery/data/api_venue_repository.dart';
import 'package:mudmar_app/features/discovery/presentation/discovery_controller.dart';
import 'package:mudmar_app/features/favorites/favorite_controller.dart';
import 'package:mudmar_app/features/profile/profile_controller.dart';
import 'package:mudmar_app/features/profile/profile_lists.dart';
import '../support/auth_fixture.dart';

void main() {
  test(
    'saving and removing refresh a previously loaded profile and empty favorites list',
    () async {
      var saved = false;
      var profileRequests = 0;
      var listRequests = 0;
      final client = MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer test-token');
        if (request.method == 'PUT') {
          saved = true;
          return http.Response('{"favorited":true}', 200);
        }
        if (request.method == 'DELETE') {
          saved = false;
          return http.Response('', 204);
        }
        if (request.url.path.endsWith('/profile')) {
          profileRequests++;
          return http.Response(
            jsonEncode({
              'user': {'name': 'Customer'},
              'favorites_count': saved ? 1 : 0,
            }),
            200,
          );
        }
        expect(request.url.path, '/api/v1/places');
        expect(request.url.queryParameters['favorites_only'], '1');
        expect(request.url.queryParameters['page'], '1');
        expect(request.url.queryParameters['per_page'], '10');
        listRequests++;
        return http.Response(
          jsonEncode({
            'data': [
              if (saved) {'id': 24, 'name': 'Saved gym', 'favorited': true},
            ],
            'current_page': 1,
            'last_page': 1,
            'total': saved ? 1 : 0,
          }),
          200,
        );
      });
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(SignedInAuthController.new),
          authClientProvider.overrideWithValue(client),
          venueRepositoryProvider.overrideWith(
            (ref) => ApiVenueRepository(
              client: client,
              baseUrl: 'http://localhost/api/v1',
              getToken: () async =>
                  (await ref.read(authProvider.future))?.token,
              onFavorites: (token, values) => ref
                  .read(catalogFavoritesProvider.notifier)
                  .merge(token, values),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      container.listen(profileProvider, (_, _) {});
      container.listen(favoritesFeedProvider, (_, _) {});
      await container.read(authProvider.future);
      expect(
        (await container.read(profileProvider.future))['favorites_count'],
        0,
      );
      expect(
        (await container.read(favoritesFeedProvider.future)).items,
        isEmpty,
      );
      container.read(catalogFavoritesProvider.notifier).merge('test-token', {
        '24': false,
      });

      await container.read(favoriteProvider('24').notifier).toggle();
      expect(
        (await container.read(profileProvider.future))['favorites_count'],
        1,
      );
      expect(
        (await container.read(favoritesFeedProvider.future)).items.single.id,
        '24',
      );
      expect(profileRequests, 2);
      expect(listRequests, 2);

      await container.read(favoriteProvider('24').notifier).toggle();
      expect(
        (await container.read(profileProvider.future))['favorites_count'],
        0,
      );
      expect(
        (await container.read(favoritesFeedProvider.future)).items,
        isEmpty,
      );
      expect(profileRequests, 3);
      expect(listRequests, 3);
    },
  );

  test(
    'failed favorite saves do not invalidate the profile revision',
    () async {
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(SignedInAuthController.new),
          authClientProvider.overrideWithValue(
            MockClient((_) async => http.Response('{}', 500)),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      container.read(catalogFavoritesProvider.notifier).merge('test-token', {
        '24': false,
      });
      final revision = container.read(favoriteRevisionProvider);
      await expectLater(
        container.read(favoriteProvider('24').notifier).toggle(),
        throwsA(isA<AuthFailure>()),
      );
      expect(container.read(favoriteRevisionProvider), revision);
    },
  );
}
