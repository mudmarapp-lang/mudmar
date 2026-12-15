import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mudmar_owner/features/auth/session_controller.dart';
import 'support.dart';

void main() {
  const user = {'id': 1, 'name': 'Owner', 'email': 'owner@example.test'};
  test('restores valid session and revokes it on logout', () async {
    final tokens = MemoryTokens('token');
    final paths = <String>[];
    final session = SessionController(
      testApi((request) async {
        paths.add(request.url.path);
        return request.url.path.endsWith('/logout')
            ? http.Response('', 204)
            : jsonResponse(user);
      }, tokens),
      tokens,
    );
    addTearDown(session.dispose);
    await session.restore();
    expect(session.status, SessionStatus.signedIn);
    await session.signOut();
    expect(tokens.value, isNull);
    expect(session.user, isNull);
    expect(session.status, SessionStatus.signedOut);
    expect(paths, ['/api/v1/me', '/api/v1/logout']);
  });
  test(
    '401 invalidates saved credentials but network failure preserves retry',
    () async {
      final tokens = MemoryTokens('token');
      var status = 503;
      final session = SessionController(
        testApi((_) async => http.Response('', status), tokens),
        tokens,
      );
      addTearDown(session.dispose);
      await session.restore();
      expect(session.status, SessionStatus.failed);
      expect(tokens.value, 'token');
      status = 401;
      await session.restore();
      expect(session.status, SessionStatus.signedOut);
      expect(tokens.value, isNull);
    },
  );
  test(
    'sign-in stores token securely and failed logout remains retryable',
    () async {
      final tokens = MemoryTokens();
      final session = SessionController(
        testApi(
          (request) async => request.url.path.endsWith('/login')
              ? jsonResponse({'user': user, 'token': 'new-token'})
              : http.Response('', 503),
          tokens,
        ),
        tokens,
      );
      addTearDown(session.dispose);
      await session.signIn('owner@example.test', 'password');
      expect(tokens.value, 'new-token');
      expect(session.status, SessionStatus.signedIn);
      await session.signOut();
      expect(tokens.value, 'new-token');
      expect(session.error, isNotNull);
    },
  );
  test('late 401 from an old token cannot expire a new session', () async {
    final tokens = MemoryTokens('old-token');
    final pending = Completer<http.Response>();
    final api = testApi((request) async {
      if (request.url.path.endsWith('/login')) {
        return jsonResponse({'user': user, 'token': 'new-token'});
      }
      return pending.future;
    }, tokens);
    final session = SessionController(api, tokens);
    addTearDown(session.dispose);
    final old = api.request('GET', 'me');
    // Let the old request capture the old credential.
    await Future<void>.delayed(Duration.zero);
    await session.signIn('owner@example.test', 'password');
    final check = expectLater(old, throwsException);
    pending.complete(http.Response('', 401));
    await check;
    expect(tokens.value, 'new-token');
    expect(session.status, SessionStatus.signedIn);
  });
}
