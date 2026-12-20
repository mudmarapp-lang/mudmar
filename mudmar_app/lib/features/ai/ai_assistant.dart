import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/network/api_config.dart';
import '../../l10n/localization.dart';
import '../auth/auth_controller.dart';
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
    final body = {
      'message': message,
      'preferences': preferences,
      ...context.toJson(),
    };
    final data = context.onPreview == null
        ? await ref
              .read(profileApiProvider)
              .request('ai/assistant', method: 'POST', body: body)
        : await _stream(body, context.onPreview!);
    return AiReply(
      data['reply'] as String,
      data['search_ready'] == true,
      Map<String, dynamic>.from(data['preferences'] as Map),
      reminderMinutes: data['reminder_minutes'] as int? ?? 60,
      action: AiAction.parse(data['action'] as String),
      questionField: data['question_field'] as String? ?? '',
      intent: data['intent'] as String? ?? 'discover',
      locationMode: data['location_mode'] as String? ?? 'keep',
      placeIds: (data['selected_place_ids'] as List? ?? []).cast<String>(),
    );
  }

  Future<Map<String, dynamic>> _stream(
    Map<String, dynamic> body,
    ValueChanged<String> preview,
  ) async {
    final session = await ref.read(authProvider.future);
    if (session == null) throw StateError('Signed out');
    final request =
        http.Request('POST', Uri.parse('${ApiConfig.baseUrl}/ai/assistant'))
          ..headers.addAll({
            'Authorization': 'Bearer ${session.token}',
            'Accept': 'application/x-ndjson',
            'Content-Type': 'application/json',
            'Accept-Language': ref.read(localeProvider).languageCode,
          })
          ..body = jsonEncode(body);
    final response = await ref
        .read(authClientProvider)
        .send(request)
        .timeout(const Duration(seconds: 45));
    bool current() =>
        ref.mounted && ref.read(authProvider).value?.token == session.token;
    if (response.statusCode != 200) {
      await response.stream.drain<void>();
      if (response.statusCode == 401 && current()) {
        await ref.read(authProvider.notifier).clearSession();
      }
      throw StateError('Assistant unavailable');
    }
    await for (final line
        in response.stream
            .timeout(const Duration(seconds: 45))
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      if (!current()) throw StateError('Account changed');
      final event = jsonDecode(line) as Map<String, dynamic>;
      if (event['preview'] is String) preview(event['preview']);
      if (event['result'] is Map) return event['result'];
      if (event.containsKey('reply')) return event;
    }
    throw StateError('Incomplete answer');
  }
}

class AiReply {
  const AiReply(
    this.text,
    this.ready,
    this.preferences, {
    this.reminderMinutes = 60,
    this.action,
    this.questionField = '',
    this.intent = 'discover',
    this.locationMode = 'keep',
    this.placeIds = const [],
  });
  final int reminderMinutes;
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
    final sort = preferences['sort'] as String? ?? 'best';
    final court = preferences['booking_type'] == 'slots';
    return VenueQuery(
      assistantSort: sort,
      slotDate: court ? preferences['date'] as String? ?? riyadhToday() : null,
      slotTime: court ? preferences['time'] as String? : null,
      slotBudget: court ? preferences['slot_budget'] as int? : null,
      minutes: court ? preferences['duration_minutes'] as int? ?? 60 : null,
      text: preferences['search'] as String? ?? '',
      category: preferences['category'] as String?,
      bookingType: preferences['booking_type'] as String?,
      sort:
          VenueSort.values.where((s) => s.name == sort).firstOrNull ??
          VenueSort.rating,
      origin: origin,
      nearby: true,
      radius: aiSearchRadius(preferences),
      filters: VenueFilters(
        amenities: (preferences['amenities'] as List? ?? [])
            .cast<String>()
            .toSet(),
        section: preferences['section'] as String?,
        maxPrice: court ? null : preferences['max_price'] as int?,
        durationDays: court ? null : preferences['duration_days'] as int?,
      ),
    );
  }
}

String riyadhToday() => DateTime.now()
    .toUtc()
    .add(const Duration(hours: 3))
    .toIso8601String()
    .substring(0, 10);
