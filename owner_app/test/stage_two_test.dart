import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_owner/app/owner_app.dart';
import 'package:mudmar_owner/app/providers.dart';
import 'stage_two_support.dart';

void main() {
  testWidgets('place list preserves server search/status/sort on load more', (
    tester,
  ) async {
    final api = StageTwoApi();
    final container = await mountStageTwo(tester, api);
    container.read(routerProvider).go('/places');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Court');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog-filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All statuses'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Draft');
    await tester.tap(find.text('Oldest first'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Name Z–A');
    await tapText(tester, 'Load more');
    final query = api.requests
        .lastWhere((request) => request.url.path.endsWith('/places'))
        .url
        .queryParameters;
    expect(query, containsPair('page', '2'));
    expect(query, containsPair('status', 'draft'));
    expect(query, containsPair('search', 'Court'));
    expect(query, containsPair('sort', 'name'));
    expect(query, containsPair('direction', 'desc'));
  });
  testWidgets('create validates fields, selects category, and saves a draft', (
    tester,
  ) async {
    final api = StageTwoApi();
    final container = await mountStageTwo(tester, api);
    container.read(routerProvider).go('/places/new');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('This field is required.'), findsWidgets);
    await tester.enterText(find.byKey(const Key('name')), 'New venue');
    await tester.enterText(find.byKey(const Key('city')), 'Riyadh');
    await tester.enterText(find.byKey(const Key('address')), 'New street');
    final category = find.byKey(const Key('category-picker'));
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    await tapText(tester, 'Padel');
    await tapText(tester, 'Save');
    expect(api.lastWrite!['status'], 'draft');
    expect(api.lastWrite!['category_id'], 3);
    expect(find.text('New venue'), findsOneWidget);
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/places/9',
    );
  });
  testWidgets(
    'edit protects unsaved changes and keeps input after a conflict',
    (tester) async {
      final api = StageTwoApi()..conflict = true;
      final container = await mountStageTwo(tester, api);
      container.read(routerProvider).go('/places/8/edit');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('name')), 'Unsaved venue');
      container.read(routerProvider).go('/more');
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tapText(tester, 'Cancel');
      await tapText(tester, 'Save');
      expect(
        find.text('This content changed. Reload it before saving again.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('name')))
            .controller!
            .text,
        'Unsaved venue',
      );
      expect(api.lastWrite!['expected_version'], 1);
      container.read(routerProvider).go('/more');
      await tester.pumpAndSettle();
      await tapText(tester, 'Confirm');
      expect(find.text('Account preferences and support'), findsOneWidget);
    },
  );
  testWidgets('amenity deltas survive paging and search without preloading', (
    tester,
  ) async {
    final api = StageTwoApi();
    final container = await mountStageTwo(tester, api);
    container.read(routerProvider).go('/places/8/amenities');
    await tester.pumpAndSettle();
    expect(
      api.requests
          .where((request) => request.url.path.endsWith('/amenity-options'))
          .length,
      1,
    );
    await tester.tap(find.text('Parking'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Load more');
    await tester.enterText(find.byType(TextField), 'Shower');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Shower'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(api.lastWrite!['amenity_add_ids'], [1]);
    expect(api.lastWrite!['amenity_remove_ids'], [2]);
    expect(api.lastWrite!.containsKey('amenity_ids'), isFalse);
  });
  testWidgets(
    'location denial preserves manual fallback and saving coordinates',
    (tester) async {
      final api = StageTwoApi();
      final container = await mountStageTwo(tester, api);
      container.read(routerProvider).go('/places/8/location');
      await tester.pumpAndSettle();
      await tapText(tester, 'Use my location');
      expect(
        find.text(
          'Location is unavailable. You can enter the address and coordinates manually.',
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('latitude')), '25');
      await tester.enterText(find.byKey(const Key('longitude')), '47');
      await tapText(tester, 'Save');
      expect(api.lastWrite!['latitude'], 25);
      expect(api.lastWrite!['longitude'], 47);
    },
  );
  testWidgets('hours editor validates format and saves selected day', (
    tester,
  ) async {
    final api = StageTwoApi();
    final container = await mountStageTwo(tester, api);
    container.read(routerProvider).go('/places/8/hours');
    await tester.pumpAndSettle();
    expect(find.text('Closed on this day'), findsOneWidget);
    await tapText(tester, 'Add interval');
    await tester.enterText(find.byType(TextFormField).first, '9:00');
    await tapText(tester, 'Save');
    expect(find.textContaining('Use HH:mm'), findsWidgets);
    await tester.enterText(find.byType(TextFormField).first, '09:00');
    await tester.enterText(find.byType(TextFormField).last, '12:00');
    await tapText(tester, 'Save');
    expect(api.lastWrite!['opens_at'], '09:00');
    expect(api.hours.length, 1);
  });
  testWidgets('photos upload multipart bytes and edit cover metadata', (
    tester,
  ) async {
    final api = StageTwoApi();
    final container = await mountStageTwo(tester, api);
    container.read(routerProvider).go('/places/8/photos');
    await tester.pumpAndSettle();
    await tapText(tester, 'Photo library');
    final upload = api.requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.url.path.endsWith('/images'),
    );
    expect(upload.headers['content-type'], startsWith('multipart/form-data'));
    expect(latin1.decode(upload.bodyBytes), contains('filename="place.png"'));
    expect(api.images.length, 1);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tapText(tester, 'Set as cover');
    expect(api.images.single['is_cover'], true);
  });
  testWidgets(
    'failed uploads wait for explicit retry and unsupported photos make no upload',
    (tester) async {
      final api = StageTwoApi()..failUpload = true;
      final picker = FakePhotoPicker();
      final container = await mountStageTwo(tester, api, picker: picker);
      container.read(routerProvider).go('/places/8/photos');
      await tester.pumpAndSettle();
      await tapText(tester, 'Photo library');
      expect(
        api.requests
            .where(
              (request) =>
                  request.method == 'POST' &&
                  request.url.path.endsWith('/images'),
            )
            .length,
        1,
      );
      expect(
        find.text(
          'Upload failed. Check whether the photo was saved before retrying.',
        ),
        findsOneWidget,
      );
      api.failUpload = false;
      await tapText(tester, 'Try again');
      expect(api.images.length, 1);
      picker.invalid = true;
      await tapText(tester, 'Photo library');
      expect(
        find.text('Choose a JPG, PNG or WebP image no larger than 10 MB.'),
        findsOneWidget,
      );
      expect(api.images.length, 1);
    },
  );
  testWidgets(
    'publication confirms and writes expected version; preview is read only',
    (tester) async {
      final api = StageTwoApi();
      final container = await mountStageTwo(tester, api);
      container.read(routerProvider).go('/places/8/status');
      await tester.pumpAndSettle();
      await tapText(tester, 'Publish place');
      expect(
        find.text('Change the visibility of this place for customers?'),
        findsOneWidget,
      );
      await tapText(tester, 'Confirm');
      expect(api.lastWrite!['status'], 'published');
      expect(api.lastWrite!['expected_version'], 1);
      container.read(routerProvider).go('/places/8/preview');
      await tester.pumpAndSettle();
      expect(find.text('A place to play'), findsOneWidget);
      expect(find.text('Edit place'), findsNothing);
      container.read(routerProvider).go('/places/8/photos?preview=true');
      await tester.pumpAndSettle();
      expect(find.text('Photo library'), findsNothing);
    },
  );
  testWidgets('billing form loads and saves organization-wide billing data', (
    tester,
  ) async {
    final api = StageTwoApi();
    final container = await mountStageTwo(tester, api);
    container.read(routerProvider).go('/organization/billing');
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('legal_name')),
      'New legal name',
    );
    await tapText(tester, 'Save');
    expect(
      api.billing['legal_name'],
      'New legal name',
      reason:
          '${api.requests.map((r) => '${r.method} ${r.url.path}')} last=${api.lastWrite}',
    );
    expect(api.billing['billing_address'], 'Riyadh');
  });
  testWidgets('read-only staff cannot open editing or organization creation', (
    tester,
  ) async {
    final api = StageTwoApi()
      ..permissions = ['places.view']
      ..canCreate = false;
    final container = await mountStageTwo(tester, api);
    container.read(routerProvider).go('/places/8');
    await tester.pumpAndSettle();
    expect(find.text('Edit place'), findsNothing);
    container.read(routerProvider).go('/places/new');
    await tester.pumpAndSettle();
    expect(find.text('Your access has changed'), findsOneWidget);
    expect(api.requests.where((request) => request.method == 'POST'), isEmpty);
  });
  testWidgets(
    'organization creation sends an idempotency key and selects the new organization',
    (tester) async {
      final api = StageTwoApi();
      final container = await mountStageTwo(tester, api);
      container.read(routerProvider).go('/organization/new');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('name')), 'Second business');
      await tapText(tester, 'Save');
      expect(api.lastWrite!['name'], 'Second business');
      expect(
        api.lastWrite!['idempotency_key'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(container.read(ownerContextProvider).organization?.id, 2);
    },
  );
  testWidgets(
    'Arabic place forms and overview support large text on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final api = StageTwoApi();
      final container = await mountStageTwo(tester, api, arabic: true);
      container.read(routerProvider).go('/places/8/edit');
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(Form))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      container.read(routerProvider).go('/places/8/preview');
      await tester.pumpAndSettle();
      expect(find.text('معاينة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'address search fills coordinates without requesting device permission',
    (tester) async {
      final api = StageTwoApi();
      final container = await mountStageTwo(tester, api);
      container.read(routerProvider).go('/places/8/location');
      await tester.pumpAndSettle();
      await tapText(tester, 'Search address');
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('latitude')))
            .controller!
            .text,
        '25.0000000',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('longitude')))
            .controller!
            .text,
        '47.0000000',
      );
      await tapText(tester, 'Save');
      expect(api.record['latitude'], 25);
    },
  );
  testWidgets(
    'photo deletion confirms cover removal and reorder uses a bounded command',
    (tester) async {
      final api = StageTwoApi();
      api.images.add({
        'id': 1,
        'path': 'places/photo.png',
        'alt_text': 'Entrance',
        'is_cover': true,
        'sort_order': 10,
      });
      final container = await mountStageTwo(tester, api);
      container.read(routerProvider).go('/places/8/photos');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tapText(tester, 'Move later');
      expect(api.lastWrite, {'direction': 'down'});
      expect(api.images.single['is_cover'], true);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tapText(tester, 'Delete');
      expect(
        find.text(
          'Deleting the cover leaves this place without a cover until you choose another photo. Continue?',
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Cancel');
      expect(api.images.length, 1);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tapText(tester, 'Delete');
      await tapText(tester, 'Confirm');
      expect(api.images, isEmpty);
    },
  );
}
