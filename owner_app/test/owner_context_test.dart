import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mudmar_owner/features/access/owner_context.dart';
import 'package:mudmar_owner/features/auth/session_controller.dart';
import 'package:mudmar_owner/features/owner/data/owner_models.dart';
import 'package:mudmar_owner/features/owner/data/owner_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support.dart';

const identity = {'id': 1, 'name': 'Owner', 'email': 'owner@example.test'};
Map<String, Object?> org(int id) => {
  'id': id,
  'name': 'Organization $id',
  'is_active': true,
};
Map<String, Object?> access(
  int id, {
  List<String> permissions = const ['places.view', 'bookings.view'],
  String scope = 'all',
}) => {
  'organization_id': id,
  'permissions': permissions,
  'access_scope': scope,
};
Map<String, Object?> place(int id) => {
  'id': id,
  'organization_id': 1,
  'name': 'Court $id',
  'status': 'published',
  'booking_type': 'both',
  'city': 'Riyadh',
  'aggregate_rating': null,
  'review_count': 0,
};

Future<void> settleContext() async {
  for (var i = 0; i < 12; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<
  ({OwnerContext workspace, SessionController session, MemoryTokens tokens})
>
setup(
  Future<http.Response> Function(http.Request) handler, {
  SharedPreferences? preferences,
}) async {
  final tokens = MemoryTokens('token');
  final api = testApi(handler, tokens);
  final session = SessionController(api, tokens)
    ..status = SessionStatus.signedIn
    ..user = OwnerUser.fromJson(identity);
  final workspace = OwnerContext(
    OwnerRepository(api),
    session,
    preferences ?? await SharedPreferences.getInstance(),
  );
  addTearDown(() {
    workspace.dispose();
    session.dispose();
  });
  await settleContext();
  return (workspace: workspace, session: session, tokens: tokens);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'auto-selects exactly one organization and trusts server permissions',
    () async {
      final calls = <String>[];
      final fixture = await setup((request) async {
        calls.add(request.url.path);
        return jsonResponse(
          request.url.path.endsWith('/access')
              ? access(1, permissions: ['places.view'], scope: 'specific')
              : envelope([org(1)]),
        );
      });
      expect(fixture.workspace.status, OwnerContextStatus.ready);
      expect(fixture.workspace.allows('places.view'), isTrue);
      expect(
        fixture.workspace.allows('places.view', organizationWide: true),
        isFalse,
      );
      expect(fixture.workspace.allows('bookings.manage'), isFalse);
      expect(calls.length, 2);
    },
  );
  test(
    'multiple organizations load only page one, then require explicit selection',
    () async {
      final fixture = await setup((request) async {
        expect(request.url.queryParameters['page'], '1');
        return jsonResponse(envelope([org(1), org(2)], total: 51, last: 3));
      });
      expect(fixture.workspace.status, OwnerContextStatus.choosing);
      expect(fixture.workspace.organizations.items.length, 2);
      expect(fixture.workspace.organization, isNull);
    },
  );
  test(
    'remembers later-page organization without fetching preceding pages',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final key =
          'owner_context_${Uri.encodeComponent('http://localhost:8000/api/v1/')}_1';
      await preferences.setString(key, jsonEncode(org(40)));
      final paths = <String>[];
      final fixture = await setup((request) async {
        paths.add(request.url.path);
        if (request.url.path.endsWith('/access')) {
          return jsonResponse(access(40));
        }
        expect(request.url.queryParameters['page'], '1');
        return jsonResponse(envelope([org(1)], total: 51, last: 3));
      }, preferences: preferences);
      expect(fixture.workspace.organization?.id, 40);
      expect(fixture.workspace.status, OwnerContextStatus.ready);
      expect(paths, [
        '/api/v1/owner/organizations',
        '/api/v1/owner/organizations/40/access',
      ]);
    },
  );
  test(
    'revoked remembered organization is cleared and selection remains available',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final key =
          'owner_context_${Uri.encodeComponent('http://localhost:8000/api/v1/')}_1';
      await preferences.setString(key, jsonEncode(org(40)));
      final fixture = await setup(
        (request) async => request.url.path.endsWith('/access')
            ? http.Response('', 403)
            : jsonResponse(envelope([org(1), org(2)], total: 2)),
        preferences: preferences,
      );
      expect(fixture.workspace.status, OwnerContextStatus.choosing);
      expect(fixture.workspace.organization, isNull);
      expect(preferences.getString(key), isNull);
    },
  );
  test('no organizations has a separate empty access state', () async {
    final fixture = await setup(
      (_) async => jsonResponse(envelope([], total: 0)),
    );
    expect(fixture.workspace.status, OwnerContextStatus.empty);
  });
  test(
    'late organization access responses cannot overwrite a newer switch',
    () async {
      final old = Completer<http.Response>();
      final fixture = await setup((request) async {
        if (request.url.path.endsWith('/1/access')) return old.future;
        if (request.url.path.endsWith('/2/access')) {
          return jsonResponse(access(2));
        }
        return jsonResponse(envelope([org(1), org(2)], total: 2));
      });
      final first = fixture.workspace.selectOrganization(
        Organization.fromJson(org(1)),
      );
      await settleContext();
      await fixture.workspace.selectOrganization(Organization.fromJson(org(2)));
      old.complete(jsonResponse(access(1)));
      await first;
      expect(fixture.workspace.organization?.id, 2);
      expect(fixture.workspace.access?.organizationId, 2);
    },
  );
  test(
    'refresh replaces revoked permissions and removes an inaccessible selected place',
    () async {
      var revoked = false;
      final fixture = await setup((request) async {
        if (request.url.path.endsWith('/me')) return jsonResponse(identity);
        if (request.url.path.endsWith('/access')) {
          return jsonResponse(
            access(
              1,
              permissions: revoked
                  ? ['places.view']
                  : ['places.view', 'bookings.view'],
            ),
          );
        }
        if (request.url.path.endsWith('/places/8')) {
          return revoked ? http.Response('', 404) : jsonResponse(place(8));
        }
        return jsonResponse(envelope([org(1)]));
      });
      await fixture.workspace.selectPlace(OwnerPlace.fromJson(place(8)));
      expect(fixture.workspace.place?.id, 8);
      revoked = true;
      await fixture.workspace.refreshAccess();
      expect(fixture.workspace.status, OwnerContextStatus.ready);
      expect(fixture.workspace.allows('bookings.view'), isFalse);
      expect(fixture.workspace.place, isNull);
    },
  );
  test('a scoped forbidden response triggers one fresh access check', () async {
    var reads = 0;
    final fixture = await setup((request) async {
      if (request.url.path.endsWith('/me')) return jsonResponse(identity);
      if (request.url.path.endsWith('/access')) {
        reads++;
        return jsonResponse(access(1));
      }
      if (request.url.path.endsWith('/places')) return http.Response('', 403);
      return jsonResponse(envelope([org(1)]));
    });
    await expectLater(
      fixture.workspace.repository.api.request(
        'GET',
        'owner/organizations/1/places',
      ),
      throwsException,
    );
    await settleContext();
    expect(reads, 2);
    expect(fixture.workspace.status, OwnerContextStatus.ready);
    // Persistent disagreement between access and the list policy must not
    // create an automatic refresh/rebuild/request loop.
    await expectLater(
      fixture.workspace.repository.api.request(
        'GET',
        'owner/organizations/1/places',
      ),
      throwsException,
    );
    await settleContext();
    expect(reads, 2);
  });
  test(
    'logout clears scoped identity, permissions and organization records',
    () async {
      final fixture = await setup((request) async {
        if (request.url.path.endsWith('/logout')) return http.Response('', 204);
        return jsonResponse(
          request.url.path.endsWith('/access') ? access(1) : envelope([org(1)]),
        );
      });
      await fixture.session.signOut();
      expect(fixture.workspace.organization, isNull);
      expect(fixture.workspace.access, isNull);
      expect(fixture.workspace.organizations.items, isEmpty);
    },
  );
  test(
    'inactive account on refresh clears credentials and notifies session',
    () async {
      final fixture = await setup((request) async {
        if (request.url.path.endsWith('/me')) return http.Response('', 403);
        return jsonResponse(
          request.url.path.endsWith('/access') ? access(1) : envelope([org(1)]),
        );
      });
      await fixture.workspace.refreshAccess();
      expect(fixture.tokens.value, isNull);
      expect(fixture.session.status, SessionStatus.signedOut);
      expect(fixture.workspace.access, isNull);
    },
  );
  test(
    'server failure on access refresh removes stale privilege until retry succeeds',
    () async {
      var fail = false;
      final fixture = await setup((request) async {
        if (request.url.path.endsWith('/me')) return jsonResponse(identity);
        if (request.url.path.endsWith('/access')) {
          return fail ? http.Response('', 503) : jsonResponse(access(1));
        }
        return jsonResponse(envelope([org(1)]));
      });
      fail = true;
      await fixture.workspace.refreshAccess();
      expect(fixture.workspace.status, OwnerContextStatus.failed);
      expect(fixture.workspace.allows('places.view'), isFalse);
      fail = false;
      await fixture.workspace.refreshAccess();
      expect(fixture.workspace.allows('places.view'), isTrue);
    },
  );
  test(
    'native interactions defer resume refresh until their result is handled',
    () async {
      var reads = 0;
      final fixture = await setup((request) async {
        if (request.url.path.endsWith('/me')) return jsonResponse(identity);
        if (request.url.path.endsWith('/access')) {
          reads++;
          return jsonResponse(access(1));
        }
        return jsonResponse(envelope([org(1)]));
      });
      final finish = fixture.workspace.deferNativeResume();
      fixture.workspace.resume();
      await settleContext();
      expect(reads, 1);
      finish();
      await settleContext();
      expect(reads, 2);
      finish();
      await settleContext();
      expect(reads, 2);
    },
  );
}
