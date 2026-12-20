import 'package:flutter/widgets.dart';
import '../../core/location/location_service.dart';
import '../discovery/domain/venue.dart';

enum AiAction {
  askQuestion('ask_question'),
  confirmLocation('confirm_location'),
  searchPlaces('search_places'),
  showResults('show_results'),
  comparePlaces('compare_places'),
  selectPlace('select_place'),
  myBookings('my_bookings'),
  upcoming('upcoming'),
  repeatBooking('repeat_booking'),
  reminder('reminder'),
  availabilityAlert('availability_alert'),
  memberships('memberships'),
  cancelBooking('cancel_booking'),
  reschedule('reschedule');

  const AiAction(this.value);
  final String value;
  static AiAction parse(String value) =>
      values.firstWhere((a) => a.value == value);
}

class AiPendingQuestion {
  const AiPendingQuestion(this.field, this.text);
  final String field, text;
  Map<String, String> toJson() => {'field': field, 'text': text};
}

String canonicalAiPlace(String value) => value
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp(r'^(?:حي|مدينه|مدينة|district|city of)\s+'), '')
    .replaceAll(RegExp(r'[\s،,.\-_]'), '');

class AiConfirmedLocation {
  const AiConfirmedLocation({
    required this.id,
    required this.label,
    required this.point,
    required this.source,
    this.aliases = const [],
  });
  final String id, label, source;
  final GeoPoint point;
  final List<String> aliases;
  bool matches(String query) => [
    label,
    ...aliases,
  ].any((name) => canonicalAiPlace(name) == canonicalAiPlace(query));
  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label.characters.take(200).join(),
    'latitude': point.latitude,
    'longitude': point.longitude,
    'source': source,
    'aliases': aliases
        .take(5)
        .map((a) => a.characters.take(100).join())
        .toList(),
  };
}

class AiRequestContext {
  const AiRequestContext({
    this.onPreview,
    this.history = const [],
    this.pendingQuestion,
    this.location,
    this.places = const [],
    this.total,
    this.filters = const {},
  });
  final ValueChanged<String>? onPreview;
  final List<Map<String, String>> history;
  final AiPendingQuestion? pendingQuestion;
  final AiConfirmedLocation? location;
  final List<Venue> places;
  final int? total;
  final Map<String, dynamic> filters;
  Map<String, dynamic> toJson() => {
    'history': history
        .skip(history.length > 12 ? history.length - 12 : 0)
        .map(
          (turn) => {
            'role': turn['role'],
            'content': (turn['content'] ?? '').characters.take(2000).join(),
          },
        )
        .toList(),
    'pending_question': pendingQuestion?.toJson(),
    'confirmed_location': location?.toJson(),
    'displayed_places': [
      for (final (index, place) in places.take(10).indexed)
        {
          'id': place.id,
          'position': index + 1,
          'name': place.name.characters.take(200).join(),
          'price': place.price,
          if (place.quotes.isNotEmpty)
            'quotes': [
              for (final q in place.quotes.take(3))
                {
                  'time': q.slot.riyadhStart.toIso8601String().substring(
                    11,
                    16,
                  ),
                  'price': q.slot.price,
                },
            ],
          'price_period': place.pricePeriod,
          'rating': place.rating,
          'distance_km': place.distance,
          'amenities': place.amenities
              .take(8)
              .map((a) => a.characters.take(100).join())
              .toList(),
          'booking_type': place.bookingType,
        },
    ],
    'last_result': total == null ? null : {'total': total, 'filters': filters},
  };
}

Map<String, dynamic>? aiLocalRefinement(
  String message,
  Map<String, dynamic> preferences, {
  AiPendingQuestion? pendingQuestion,
  Map<String, String> amenityNames = const {},
}) {
  if (preferences.isEmpty ||
      (pendingQuestion != null && pendingQuestion.field != 'max_price')) {
    return null;
  }
  final value = canonicalAiPlace(message);
  if ([
        'الاعليتقييما',
        'الاعلىتقييما',
        'الاعليتقييمًا',
        'الاعليتقييم',
        'highestrated',
        'sortbyrating',
      ].contains(value) &&
      pendingQuestion == null) {
    return {...preferences, 'sort': 'rating'};
  }
  if ([
        'ارخص',
        'ابيارخص',
        'خياراتارخص',
        'ارخصشوي',
        'cheaper',
        'alittlecheaper',
        'lowestprice',
      ].contains(value) &&
      pendingQuestion == null) {
    return {...preferences, 'sort': 'price'};
  }
  if (pendingQuestion == null) {
    final removal = RegExp(
      r'^(?:بدون|شيل|احذف|remove|without)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(message.trim());
    if (removal != null) {
      final name = canonicalAiPlace(
        removal.group(1)!,
      ).replaceFirst(RegExp('^ال'), '');
      final slug = amenityNames.entries
          .where(
            (a) => [a.key, a.value].any(
              (label) =>
                  canonicalAiPlace(label).replaceFirst(RegExp('^ال'), '') ==
                  name,
            ),
          )
          .firstOrNull
          ?.key;
      if (slug != null) {
        return {
          ...preferences,
          'amenities': (preferences['amenities'] as List? ?? [])
              .where((a) => a != slug)
              .toList(),
        };
      }
    }
  }
  final digits = message.trim().replaceAllMapped(
    RegExp('[٠-٩]'),
    (m) => '٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!).toString(),
  );
  if (preferences['duration_days'] != null &&
      preferences['booking_type'] != 'slots') {
    final explicitBudget = RegExp(
      r'^(?:ميزانيتي|الميزانية|حدي|خل الميزانية|غير الميزانية إلى|غيّر الميزانية إلى|my budget is|budget|set budget to)\s*(?:SAR\s*)?(\d+)\s*(?:ريال|SAR)?$',
      caseSensitive: false,
    ).firstMatch(digits);
    final price = int.tryParse(explicitBudget?.group(1) ?? '');
    if (price != null && price <= 1000000) {
      return {...preferences, 'max_price': price};
    }
  }
  // A bare amount is meaningful only in response to an explicit budget question.
  if (pendingQuestion?.field == 'max_price' &&
      preferences['duration_days'] != null &&
      preferences['booking_type'] != 'slots') {
    final number = message.trim().replaceAllMapped(
      RegExp('[٠-٩]'),
      (m) => '٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!).toString(),
    );
    final price = int.tryParse(
      number.replaceAll(
        RegExp(r'\s*(?:ريال|SAR)\s*', caseSensitive: false),
        '',
      ),
    );
    if (price != null && price >= 0 && price <= 1000000) {
      return {...preferences, 'max_price': price};
    }
  }
  return null;
}
