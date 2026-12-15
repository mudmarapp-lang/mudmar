import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/app/providers.dart';
import 'package:mudmar_owner/features/places/place_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'owner_context_test.dart' show identity, org, access, place;
import 'support.dart';

class StageTwoApi {
  Map<String, dynamic> record = {
    ...place(8),
    'category_id': 3,
    'category': {'id': 3, 'name': 'Padel'},
    'name': 'Court 8',
    'description': 'A place to play',
    'city': 'Riyadh',
    'address': 'Street 1',
    'district': 'North',
    'phone': '0551234567',
    'whatsapp': '',
    'status': 'draft',
    'booking_type': 'both',
    'section': 'both',
    'latitude': '24.7000000',
    'longitude': '46.6000000',
    'cancellation_notice_hours': 12,
    'content_version': 1,
  };
  List<String> permissions = [
    'places.view',
    'places.manage',
    'bookings.view',
    'organizations.manage',
    'billing.view',
    'billing.manage',
  ];
  final requests = <http.Request>[];
  Map<String, dynamic>? lastWrite;
  bool conflict = false, failUpload = false, canCreate = true;
  final images = <Map<String, dynamic>>[];
  final hours = <Map<String, dynamic>>[];
  Map<String, dynamic> organization = {
    ...org(1),
    'contact_email': 'owner@example.test',
    'contact_phone': '0551234567',
  };
  Map<String, dynamic> billing = {
    'legal_name': 'Registered business',
    'billing_address': 'Riyadh',
  };
  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    final query = request.url.queryParameters;
    final body =
        request.headers['content-type']?.startsWith('application/json') == true
        ? jsonDecode(request.body) as Map<String, dynamic>
        : <String, dynamic>{};
    if (path.endsWith('/me')) return jsonResponse(identity);
    if (path.endsWith('/access')) {
      return jsonResponse({
        ...access(
          int.parse(
            RegExp(r'organizations/(\d+)/access').firstMatch(path)!.group(1)!,
          ),
          permissions: permissions,
        ),
        'can_create_organization': canCreate,
      });
    }
    if (path.endsWith('/owner/organizations')) {
      if (request.method == 'POST') {
        lastWrite = body;
        return jsonResponse({...organization, 'id': 2, ...body}, 201);
      }
      return jsonResponse(envelope([organization]));
    }
    if (path.endsWith('/organizations/1')) {
      if (request.method == 'PATCH') {
        organization = {...organization, ...body};
        lastWrite = body;
      }
      return jsonResponse(organization);
    }
    if (path.endsWith('/billing')) {
      if (request.method == 'PUT') {
        billing = body;
        lastWrite = body;
      }
      return jsonResponse(billing);
    }
    if (path.endsWith('/categories')) {
      return jsonResponse(
        envelope([
          {'id': 3, 'name': 'Padel'},
        ]),
      );
    }
    if (path.endsWith('/amenity-options')) {
      final page = int.parse(query['page'] ?? '1');
      final second = page == 2 || query['search'] == 'Shower';
      return jsonResponse(
        envelope(
          [
            {
              'id': second ? 2 : 1,
              'name': second ? 'Shower' : 'Parking',
              'selected': second,
            },
          ],
          page: page,
          last: query.containsKey('search') ? 1 : 2,
          total: 2,
        ),
      );
    }
    if (path.endsWith('/amenities')) {
      return jsonResponse(
        envelope([
          {'id': 2, 'name': 'Shower'},
        ]),
      );
    }
    if (path.endsWith('/images')) {
      if (request.method == 'POST') {
        if (failUpload) return http.Response('', 503);
        images.add({
          'id': images.length + 1,
          'path': 'places/photo.png',
          'alt_text': '',
          'is_cover': false,
          'sort_order': 10,
        });
        return jsonResponse(images.last, 201);
      }
      return jsonResponse(envelope(images, total: images.length));
    }
    if (path.contains('/images/')) {
      final id = int.parse(path.split('/images/')[1].split('/')[0]);
      if (path.endsWith('/move')) {
        lastWrite = body;
        return http.Response('', 204);
      }
      if (request.method == 'DELETE') {
        images.removeWhere((image) => image['id'] == id);
        return http.Response('', 204);
      }
      final image = images.firstWhere((image) => image['id'] == id);
      image.addAll(body);
      lastWrite = body;
      return jsonResponse(image);
    }
    if (path.endsWith('/hours')) {
      if (request.method == 'POST') {
        lastWrite = body;
        hours.add({...body, 'id': hours.length + 1});
        return jsonResponse(hours.last, 201);
      }
      return jsonResponse(
        envelope(
          hours
              .where((hour) => '${hour['weekday']}' == query['weekday'])
              .toList(),
          total: hours.length,
        ),
      );
    }
    if (path.contains('/hours/')) {
      final id = int.parse(path.split('/hours/')[1]);
      if (request.method == 'DELETE') {
        hours.removeWhere((hour) => hour['id'] == id);
        return http.Response('', 204);
      }
      hours.firstWhere((hour) => hour['id'] == id).addAll(body);
      lastWrite = body;
      return jsonResponse(hours.firstWhere((hour) => hour['id'] == id));
    }
    if (path.endsWith('/places')) {
      if (request.method == 'POST') {
        lastWrite = body;
        record = {...record, ...body, 'id': 9, 'content_version': 1};
        return jsonResponse(record, 201);
      }
      final page = int.parse(query['page'] ?? '1');
      return jsonResponse(envelope([record], page: page, last: 2, total: 26));
    }
    if (RegExp(r'/places/\d+$').hasMatch(path)) {
      if (request.method == 'PATCH') {
        lastWrite = body;
        if (conflict) return http.Response('', 409);
        record = {
          ...record,
          ...body,
          'content_version': (record['content_version'] as int) + 1,
        };
      }
      return jsonResponse(record);
    }
    return http.Response('', 404);
  }
}

class FakePhotoPicker implements PhotoPicker {
  bool invalid = false;
  @override
  Future<UploadPhoto?> pick({bool camera = false}) async {
    if (invalid) throw const FormatException('Invalid image');
    return UploadPhoto(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aF5sAAAAASUVORK5CYII=',
      ),
      'place.png',
    );
  }
}

class FakeLocation implements OwnerLocationService {
  @override
  Future<bool> mapsConfigured() async => false;
  @override
  Future<LocationPoint> current() async =>
      throw StateError('Permission denied');
  @override
  Future<List<LocationPoint>> search(String address) async => [
    const LocationPoint(25, 47),
  ];
}

Future<ProviderContainer> mountStageTwo(
  WidgetTester tester,
  StageTwoApi api, {
  bool arabic = false,
  FakePhotoPicker? picker,
}) async {
  SharedPreferences.setMockInitialValues({
    'owner_locale': arabic ? 'ar' : 'en',
  });
  final container = ProviderContainer(
    overrides: [
      preferencesProvider.overrideWithValue(
        await SharedPreferences.getInstance(),
      ),
      tokenStoreProvider.overrideWithValue(MemoryTokens('test-token')),
      httpClientProvider.overrideWithValue(MockClient(api.handle)),
      photoPickerProvider.overrideWithValue(picker ?? FakePhotoPicker()),
      ownerLocationProvider.overrideWithValue(FakeLocation()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const OwnerApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> tapText(WidgetTester tester, String text) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final finder = find.text(text).last;
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
