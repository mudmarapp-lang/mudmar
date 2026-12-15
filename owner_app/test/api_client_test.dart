import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mudmar_owner/core/network/api_client.dart';
import 'package:mudmar_owner/core/network/api_config.dart';
import 'package:mudmar_owner/core/pagination/page.dart';
import 'package:mudmar_owner/features/owner/data/owner_repository.dart';
import 'support.dart';

void main() {
  test('environment rejects insecure production and off-origin paths', () {
    expect(
      () => ApiConfig(
        environment: AppEnvironment.production,
        baseUrl: 'http://example.com/api/v1',
      ),
      throwsArgumentError,
    );
    final config = ApiConfig(
      environment: AppEnvironment.production,
      baseUrl: 'https://api.mudmar.com/api/v1',
    );
    for (final path in [
      'https://evil.test',
      '//evil.test',
      '../me',
      'owner/%2e%2e/me',
      'me?x=1',
      'me#test',
    ]) {
      expect(() => config.endpoint(path), throwsArgumentError);
    }
    expect(
      config.endpoint('me').toString(),
      'https://api.mudmar.com/api/v1/me',
    );
  });
  test('bounded queries reject invalid sizes and preserve filters', () {
    for (final size in [0, 101]) {
      expect(() => PageQuery(perPage: size), throwsArgumentError);
    }
    expect(() => PageQuery(page: 0), throwsArgumentError);
    final query = PageQuery(
      filters: {'search': 'ملعب', 'status': 'published', 'sort': 'name'},
    ).atPage(3);
    expect(query.parameters, {
      'page': '3',
      'per_page': '25',
      'search': 'ملعب',
      'status': 'published',
      'sort': 'name',
    });
  });
  test(
    'repository parses Laravel top-level pagination and stored ratings',
    () async {
      final tokens = MemoryTokens('private-token');
      final api = testApi((request) async {
        expect(request.url.path, '/api/v1/owner/organizations/4/places');
        expect(request.url.queryParameters['page'], '2');
        expect(request.url.queryParameters['status'], 'published');
        expect(request.headers['Authorization'], 'Bearer private-token');
        expect(request.headers['Accept-Language'], 'ar');
        expect(request.followRedirects, isFalse);
        return jsonResponse(
          envelope(
            [
              {
                'id': 8,
                'organization_id': 4,
                'name': 'الياسمين',
                'status': 'published',
                'booking_type': 'both',
                'city': 'الرياض',
                'aggregate_rating': 4.8,
                'review_count': 31,
              },
            ],
            page: 2,
            last: 3,
            total: 51,
          ),
        );
      }, tokens);
      final page = await OwnerRepository(
        api,
      ).places(4, PageQuery(page: 2, filters: {'status': 'published'}));
      expect(page.items.single.name, 'الياسمين');
      expect(page.items.single.rating, 4.8);
      expect(page.items.single.reviewCount, 31);
      expect(page.hasMore, isTrue);
    },
  );
  test('public login never attaches a saved bearer token', () async {
    final api = testApi((request) async {
      expect(request.headers.containsKey('Authorization'), isFalse);
      return jsonResponse({});
    }, MemoryTokens('old-secret'));
    await api.request('POST', 'owner/login', authenticated: false);
  });
  test('401 HTML still expires session; 403 does not expire session', () async {
    final tokens = MemoryTokens('token');
    var expired = 0;
    var status = 403;
    final api =
        testApi(
            (_) async => http.Response('<html>error</html>', status),
            tokens,
          )
          ..onUnauthorized = (_) async {
            expired++;
          };
    await expectLater(
      api.request('GET', 'me'),
      throwsA(
        isA<ApiFailure>().having(
          (f) => f.kind,
          'kind',
          ApiFailureKind.forbidden,
        ),
      ),
    );
    expect(expired, 0);
    status = 401;
    await expectLater(
      api.request('GET', 'me'),
      throwsA(
        isA<ApiFailure>().having(
          (f) => f.kind,
          'kind',
          ApiFailureKind.unauthorized,
        ),
      ),
    );
    expect(expired, 1);
  });
  test(
    'validation is available for forms but diagnostics redact server text',
    () async {
      final api = testApi(
        (_) async => jsonResponse({
          'message': 'secret',
          'errors': {
            'email': ['sensitive@example.test'],
          },
        }, 422),
        MemoryTokens(),
      );
      try {
        await api.request('POST', 'owner/login', authenticated: false);
        fail('Expected failure');
      } on ApiFailure catch (failure) {
        expect(failure.fieldErrors['email'], ['sensitive@example.test']);
        expect(failure.toString(), isNot(contains('sensitive')));
        expect(failure.toString(), isNot(contains('secret')));
      }
    },
  );
  test('malformed success responses fail safely', () async {
    final api = testApi(
      (_) async => http.Response('invalid', 200),
      MemoryTokens('token'),
    );
    await expectLater(
      api.request('GET', 'me'),
      throwsA(
        isA<ApiFailure>().having(
          (f) => f.kind,
          'kind',
          ApiFailureKind.invalidResponse,
        ),
      ),
    );
    expect(
      () => Page<int>.fromJson({'data': []}, (_) => 1),
      throwsFormatException,
    );
  });
}
