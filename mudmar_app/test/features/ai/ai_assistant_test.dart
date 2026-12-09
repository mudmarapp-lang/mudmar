import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/location/location_service.dart';
import 'package:mudmar_app/features/ai/ai_assistant.dart';

void main() {
  test(
    'AI queries always require an origin and apply radius with text filters',
    () {
      const origin = GeoPoint(24.7, 46.6);
      for (final radius in [null, 200, 15, double.nan]) {
        final reply = AiReply('', true, {
          'search': 'venue name',
          'use_location': false,
          'radius_km': radius,
        });
        final query = reply.query(origin);
        expect(query.nearby, isTrue);
        expect(query.origin, origin);
        expect(query.radius, 15);
        expect(query.text, 'venue name');
      }
      expect(() => const AiReply('', true, {}).query(null), throwsStateError);
    },
  );

  test('requested smaller radii remain bounded and valid', () {
    expect(aiSearchRadius({'radius_km': 3}), 3);
    expect(aiSearchRadius({'radius_km': -1}), .1);
  });

  test(
    'explicit place extraction separates locations from budgets and current location',
    () {
      expect(requestedAiLocation('نادي في جدة بحدود ٣٠٠ ريال'), 'جدة');
      expect(requestedAiLocation('نادي بالياسمين بحدود ٣٠٠ ريال'), 'الياسمين');
      expect(requestedAiLocation('A gym in Jeddah with a pool'), 'Jeddah');
      expect(requestedAiLocation('نادي في حدود ٣٠٠ ريال'), isNull);
      expect(requestedAiLocation('نادي قريب مني'), isNull);
      expect(requestedAiLocation('A gym around SAR 300'), isNull);
    },
  );

  test('a clarification question cannot start catalog search', () {
    expect(
      const AiReply(
        'أي نشاط تفضّل',
        true,
        {},
        action: AiAction.askQuestion,
        questionField: 'category',
      ).canSearch,
      isFalse,
    );
    expect(
      const AiReply(
        'Which activity',
        false,
        {},
        action: AiAction.askQuestion,
        questionField: 'category',
      ).canSearch,
      isFalse,
    );
    expect(const AiReply('أبحث لك الآن', true, {}).canSearch, isTrue);
    expect(const AiReply('أحتاج تفاصيل أكثر', false, {}).canSearch, isFalse);
  });
  test(
    'request context caps history and uses displayed position with stable place identity',
    () {
      const location = AiConfirmedLocation(
        id: 'google-id',
        label: 'حي الياسمين',
        point: GeoPoint(24.8, 46.6),
        source: 'google',
        aliases: ['الياسمين'],
      );
      final context = AiRequestContext(
        history: List.generate(20, (i) => {'role': 'user', 'content': '$i'}),
        pendingQuestion: const AiPendingQuestion(
          'max_price',
          'What is your budget?',
        ),
        location: location,
      );
      final data = context.toJson();
      expect(data['history'], hasLength(12));
      expect(data['history'].first['content'], '8');
      expect(data['pending_question']['field'], 'max_price');
      expect(data['confirmed_location']['id'], 'google-id');
      expect(location.matches('حَيّ الياسمين'), isTrue);
      expect(location.matches('جدة'), isFalse);
    },
  );

  test(
    'simple refinements preserve unrelated preferences and avoid guessing bare amounts',
    () {
      final prefs = {
        'max_price': 300,
        'duration_days': 30,
        'amenities': ['pool'],
        'radius_km': 15,
      };
      final cheaper = aiLocalRefinement('أرخص', prefs)!;
      expect(cheaper['sort'], 'price');
      expect(cheaper['amenities'], ['pool']);
      expect(cheaper['max_price'], 300);
      expect(aiLocalRefinement('٣٥٠', prefs), isNull);
      expect(aiLocalRefinement('ميزانيتي ٤٠٠ ريال', prefs)?['max_price'], 400);
      expect(
        aiLocalRefinement(
          'بدون المسبح',
          prefs,
          amenityNames: {'pool': 'مسبح'},
        )?['amenities'],
        isEmpty,
      );
      expect(
        aiLocalRefinement(
          '٣٥٠',
          prefs,
          pendingQuestion: const AiPendingQuestion(
            'max_price',
            'Monthly budget',
          ),
        )?['max_price'],
        350,
      );
    },
  );
}
