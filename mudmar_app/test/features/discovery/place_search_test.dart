import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/location/place_search_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('sa.mudmar/places');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final service = NativePlaceSearchService();
  const suggestion = PlaceSuggestion(id: 'tower', title: 'برج المملكة');

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'autocomplete preserves place names and resolves selected coordinates',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'search') {
          return [
            {
              'id': 'tower',
              'title': 'برج المملكة',
              'subtitle': 'الرياض، السعودية',
            },
          ];
        }
        if (call.method == 'resolve') {
          return {
            'latitude': 24.711,
            'longitude': 46.674,
            'countryCode': 'SA',
            'city': 'الرياض',
            'neighborhood': 'العليا',
          };
        }
        return null;
      });
      final results = await service.search(' برج المملكة ');
      expect(results.single.title, 'برج المملكة');
      expect(calls.single.arguments, {
        'query': 'برج المملكة',
        'language': 'ar',
      });
      final result = await service.resolve(results.single);
      expect(result.point.latitude, 24.711);
      expect(result.address.label, 'برج المملكة · الرياض · العليا');
      expect(calls.last.arguments, {'id': 'tower', 'language': 'ar'});
      await service.endSession();
      expect(calls.last.method, 'endSession');
    },
  );

  test(
    'English locale is sent to native search and place resolution',
    () async {
      final englishService = NativePlaceSearchService(languageCode: 'en');
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return call.method == 'search'
            ? <dynamic>[]
            : {'latitude': 24.711, 'longitude': 46.674, 'countryCode': 'SA'};
      });
      await englishService.search('Kingdom Tower');
      await englishService.resolve(suggestion);
      expect(
        calls.map((call) => (call.arguments as Map)['language']),
        everyElement('en'),
      );
    },
  );

  test('rejects coordinates without confirmed Saudi country code', () async {
    for (final country in ['AE', null]) {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => {
          'latitude': 25.2,
          'longitude': 55.3,
          'countryCode': country,
        },
      );
      await expectLater(service.resolve(suggestion), throwsStateError);
    }
  });
}
