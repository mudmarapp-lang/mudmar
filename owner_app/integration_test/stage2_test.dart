import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mudmar_owner/app/owner_app.dart';
import '../test/stage_two_support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('owner creates and manages a place on a native phone', (
    tester,
  ) async {
    final api = StageTwoApi();
    final container = await mountStageTwo(tester, api);
    try {
      container.read(routerProvider).go('/places/new');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('name')), 'Native venue');
      await tester.enterText(find.byKey(const Key('city')), 'Riyadh');
      await tester.enterText(find.byKey(const Key('address')), 'Native street');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tapText(tester, 'Category: Select');
      await tapText(tester, 'Padel');
      await tapText(tester, 'Save');
      expect(api.record['status'], 'draft');
      expect(api.record['id'], 9);
      container.read(routerProvider).go('/places/9/edit');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('name')),
        'Updated native venue',
      );
      await tapText(tester, 'Save');
      expect(api.record['name'], 'Updated native venue');
      container.read(routerProvider).go('/places/9/amenities');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Parking'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Save');
      expect(api.lastWrite!['amenity_add_ids'], [1]);
      container.read(routerProvider).go('/places/9/hours');
      await tester.pumpAndSettle();
      await tapText(tester, 'Add interval');
      await tester.enterText(find.byType(TextFormField).first, '10:00');
      await tester.enterText(find.byType(TextFormField).last, '12:00');
      await tapText(tester, 'Save');
      expect(api.hours.length, 1);
      container.read(routerProvider).go('/places/9/photos');
      await tester.pumpAndSettle();
      await tapText(tester, 'Photo library');
      expect(api.images.length, 1);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tapText(tester, 'Set as cover');
      expect(api.images.single['is_cover'], true);
      container.read(routerProvider).go('/places/9/location');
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
      expect(api.record['latitude'], 25);
      container.read(routerProvider).go('/places/9/status');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Draft'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Published');
      await tapText(tester, 'Save');
      await tapText(tester, 'Confirm');
      expect(api.record['status'], 'published');
      container.read(routerProvider).go('/places/9/preview');
      await tester.pumpAndSettle();
      expect(find.text('Updated native venue'), findsOneWidget);
      expect(find.text('Edit place'), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
