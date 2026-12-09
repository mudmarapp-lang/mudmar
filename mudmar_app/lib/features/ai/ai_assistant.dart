import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import '../profile/profile_controller.dart';
import 'ai_conversation.dart';
export 'ai_conversation.dart';
import '../discovery/domain/venue.dart';
import '../../core/location/location_service.dart';

const aiMaxRadiusKm = 15.0;

double aiSearchRadius(Map<String, dynamic> preferences) {
  final value = preferences['radius_km'];
  return value is num && value.isFinite
      ? value.toDouble().clamp(.1, aiMaxRadiusKm)
      : aiMaxRadiusKm;
}

/// Detect explicit geographic requests before sending the conversation to AI.
/// Ambiguous or unmatched phrasing is still handled by the structured AI reply.
String? requestedAiLocation(String text) {
  final arabic = RegExp(
    r'(في\s+(?:حي\s+)?|بحي\s*|بال|حول\s+|قريب\s+من\s+|الموقع\s+(?:إلى|الى)\s+|(?:خلها|خله|خلّه|غيّر|غير)\s+(?:الموقع\s+)?(?:لـ?|إلى|الى|بـ?)\s*)([^،,.!?؟]+)',
  ).firstMatch(text);
  if (arabic != null) {
    var name = arabic
        .group(2)!
        .split(
          RegExp(
            r'\s+(?:بحدود|بميزانية|ميزاني|مع|وفيه|فيه|بسعر|تحت|حتى|شهري|بكرة|غدا|اليوم|الساعة)',
          ),
        )
        .first
        .trim();
    if (arabic.group(1) == 'بال') name = 'ال$name';
    if (name.isNotEmpty &&
        !RegExp(r'موقعي|الحالي|مني|القرب').hasMatch(name) &&
        !RegExp(r'^(?:حدود|نطاق|ميزانية|[٠-٩0-9])').hasMatch(name)) {
      return name.characters.take(100).join();
    }
  }
  final english = RegExp(
    r'\b(?:in|near|around|location to)\s+(.+?)(?=\s+(?:with|under|budget|for|today|tomorrow)\b|[,!?]|$)',
    caseSensitive: false,
  ).firstMatch(text);
  final name = english?.group(1)?.trim();
  return name == null ||
          RegExp(
            r'^(?:(?:me|my location|here|current location)$|(?:SAR|[0-9]))',
            caseSensitive: false,
          ).hasMatch(name)
      ? null
      : name;
}

final aiAssistantProvider = Provider((ref) => AiAssistant(ref));

class AiAssistant {
  AiAssistant(this.ref);
  final Ref ref;

  Future<AiReply> send(
    String message,
    Map<String, dynamic> preferences, {
    AiRequestContext context = const AiRequestContext(),
  }) async {
    final data = await ref
        .read(profileApiProvider)
        .request(
          'ai/assistant',
          method: 'POST',
          body: {
            'message': message,
            'preferences': preferences,
            ...context.toJson(),
          },
        );
    return AiReply(
      data['reply'] as String,
      data['search_ready'] == true,
      Map<String, dynamic>.from(data['preferences'] as Map),
      action: AiAction.parse(data['action'] as String),
      questionField: data['question_field'] as String? ?? '',
      intent: data['intent'] as String? ?? 'discover',
      locationMode: data['location_mode'] as String? ?? 'keep',
      placeIds: (data['selected_place_ids'] as List? ?? []).cast<String>(),
    );
  }
}

class AiReply {
  const AiReply(
    this.text,
    this.ready,
    this.preferences, {
    this.action,
    this.questionField = '',
    this.intent = 'discover',
    this.locationMode = 'keep',
    this.placeIds = const [],
  });
  final AiAction? action;
  final String questionField, intent, locationMode;
  final List<String> placeIds;
  AiAction get nextAction =>
      action ?? (ready ? AiAction.searchPlaces : AiAction.askQuestion);
  final String text;
  final bool ready;
  bool get canSearch => nextAction == AiAction.searchPlaces;
  final Map<String, dynamic> preferences;

  VenueQuery query(GeoPoint? origin) {
    if (origin == null) {
      throw StateError('An AI search requires a selected location');
    }
    return VenueQuery(
      text: preferences['search'] as String? ?? '',
      category: preferences['category'] as String?,
      bookingType: preferences['booking_type'] as String?,
      sort: VenueSort.values.byName(preferences['sort'] as String? ?? 'rating'),
      origin: origin,
      nearby: true,
      radius: aiSearchRadius(preferences),
      filters: VenueFilters(
        amenities: (preferences['amenities'] as List? ?? [])
            .cast<String>()
            .toSet(),
        section: preferences['section'] as String?,
        maxPrice: preferences['max_price'] as int?,
        durationDays: preferences['duration_days'] as int?,
      ),
    );
  }
}
