import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../profile/profile_controller.dart';
import '../discovery/domain/venue.dart';
import '../../core/location/location_service.dart';

final aiAssistantProvider = Provider((ref) => AiAssistant(ref));

class AiAssistant {
  AiAssistant(this.ref);
  final Ref ref;

  Future<AiReply> send(String message, Map<String, dynamic> preferences) async {
    final data = await ref
        .read(profileApiProvider)
        .request(
          'ai/assistant',
          method: 'POST',
          body: {'message': message, 'preferences': preferences},
        );
    return AiReply(
      data['reply'] as String,
      data['search_ready'] == true,
      Map<String, dynamic>.from(data['preferences'] as Map),
    );
  }
}

class AiReply {
  const AiReply(this.text, this.ready, this.preferences);
  final String text;
  final bool ready;
  final Map<String, dynamic> preferences;

  VenueQuery query(GeoPoint? origin) => VenueQuery(
    text: preferences['search'] as String? ?? '',
    category: preferences['category'] as String?,
    bookingType: preferences['booking_type'] as String?,
    sort: VenueSort.values.byName(preferences['sort'] as String? ?? 'rating'),
    origin: preferences['use_location'] == true ? origin : null,
    nearby:
        preferences['use_location'] == true &&
        origin != null &&
        (preferences['search'] as String? ?? '').isEmpty,
    radius: (preferences['radius_km'] as num?)?.toDouble() ?? 5,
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
