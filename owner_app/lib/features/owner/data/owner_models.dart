import '../../../core/pagination/page.dart';

int integer(Json json, String key) => json[key] as int;
List<int> ids(Object? value) =>
    List<int>.unmodifiable((value as List).cast<int>());

class OwnerUser {
  OwnerUser.fromJson(Json json)
    : id = integer(json, 'id'),
      name = json['name'] as String,
      email = json['email'] as String? ?? '',
      isAdmin = json['is_admin'] as bool? ?? false;
  final bool isAdmin;
  final int id;
  final String name, email;
}

class Organization {
  Organization.fromJson(Json json)
    : id = integer(json, 'id'),
      name = json['name'] as String,
      isActive = json['is_active'] as bool,
      contactEmail = json['contact_email'] as String? ?? '',
      contactPhone = json['contact_phone'] as String? ?? '';
  final String contactEmail, contactPhone;
  final int id;
  final String name;
  final bool isActive;
}

class OwnerAccess {
  OwnerAccess.fromJson(Json json)
    : organizationId = integer(json, 'organization_id'),
      permissions = Set<String>.unmodifiable(
        (json['permissions'] as List).cast<String>(),
      ),
      scope = json['access_scope'] as String,
      canCreateOrganization = json['can_create_organization'] as bool? ?? false;
  final bool canCreateOrganization;
  final int organizationId;
  final Set<String> permissions;
  final String scope;
  bool allows(String permission, {bool organizationWide = false}) =>
      permissions.contains(permission) && (!organizationWide || scope == 'all');
}

class OwnerPlace {
  OwnerPlace.fromJson(Json json)
    : id = integer(json, 'id'),
      organizationId = integer(json, 'organization_id'),
      name = json['name'] as String,
      status = json['status'] as String,
      bookingType = json['booking_type'] as String,
      city = json['city'] as String,
      rating = (json['aggregate_rating'] as num?)?.toDouble(),
      reviewCount = integer(json, 'review_count'),
      categoryId = json['category_id'] as int? ?? 0,
      categoryName = (json['category'] as Map?)?['name'] as String? ?? '',
      address = json['address'] as String? ?? '',
      district = json['district'] as String? ?? '',
      description = json['description'] as String? ?? '',
      phone = json['phone'] as String? ?? '',
      whatsapp = json['whatsapp'] as String? ?? '',
      section = json['section'] as String? ?? 'both',
      latitude = double.tryParse('${json['latitude']}'),
      longitude = double.tryParse('${json['longitude']}'),
      cancellationNoticeHours = json['cancellation_notice_hours'] as int? ?? 12,
      version = json['content_version'] as int? ?? 1;
  final int id,
      organizationId,
      reviewCount,
      categoryId,
      cancellationNoticeHours,
      version;
  final String address,
      district,
      description,
      phone,
      whatsapp,
      section,
      categoryName;
  final double? latitude, longitude;
  final String name, status, bookingType, city;
  final double? rating;
}

class OwnerResource {
  OwnerResource.fromJson(Json json)
    : id = integer(json, 'id'),
      placeId = integer(json, 'place_id'),
      name = json['name'] as String,
      slotIntervalMinutes = integer(json, 'slot_interval_minutes'),
      isActive = json['is_active'] as bool;
  final int id, placeId, slotIntervalMinutes;
  final String name;
  final bool isActive;
}

class OwnerPackage {
  OwnerPackage.fromJson(Json json)
    : id = integer(json, 'id'),
      placeId = integer(json, 'place_id'),
      name = json['name'] as String,
      benefitType = json['benefit_type'] as String,
      priceRiyal = integer(json, 'price_riyal'),
      validityDays = integer(json, 'validity_days'),
      sessionCount = json['session_count'] as int?,
      sessionDurationMinutes = json['session_duration_minutes'] as int?,
      isActive = json['is_active'] as bool;
  final int id, placeId, priceRiyal, validityDays;
  final int? sessionCount, sessionDurationMinutes;
  final String name, benefitType;
  final bool isActive;
}

/// Current place booking list is a summary, not an owner booking detail contract.
class OwnerBooking {
  OwnerBooking.fromJson(Json json)
    : id = integer(json, 'id'),
      placeId = integer(json, 'place_id'),
      reference = json['reference'] as String,
      type = json['type'] as String,
      status = (json['booking_status'] ?? json['status']) as String,
      paymentStatus = json['payment_status'] as String?,
      paymentNeedsReview = json['payment_needs_review'] == true,
      accessStatus = json['access_status'] as String?,
      totalRiyal = json['total_riyal'] as int?,
      createdAt = DateTime.parse(json['created_at'] as String);
  final int id, placeId;
  final int? totalRiyal;
  final bool paymentNeedsReview;
  final String? paymentStatus, accessStatus;
  final String reference, type, status;
  final DateTime createdAt;
}

class OwnerMember {
  OwnerMember.fromJson(Json json)
    : id = integer(json, 'id'),
      userId = integer(json, 'user_id'),
      name = json['name'] as String,
      email = json['email'] as String? ?? '',
      isOwner = json['is_owner'] as bool,
      isActive = json['is_active'] as bool,
      scope = json['access_scope'] as String,
      roleIds = ids(json['role_ids']),
      placeIds = ids(json['place_ids']);
  final int id, userId;
  final String name, email, scope;
  final bool isOwner, isActive;
  final List<int> roleIds, placeIds;
}

class OwnerRole {
  OwnerRole.fromJson(Json json)
    : id = integer(json, 'id'),
      organizationId = integer(json, 'organization_id'),
      name = json['name'] as String,
      description = json['description'] as String?,
      systemKey = json['system_key'] as String?,
      membershipCount = json['memberships_count'] as int?,
      permissions = Set<String>.unmodifiable(
        (json['permissions'] as List).cast<String>(),
      );
  final int id, organizationId;
  final String name;
  final String? description, systemKey;
  final int? membershipCount;
  final Set<String> permissions;
}

class OwnerPermission {
  OwnerPermission.fromJson(Json json)
    : code = json['code'] as String,
      label = json['label'] as String;
  final String code, label;
}

class ReferenceItem {
  ReferenceItem.fromJson(Json json)
    : id = integer(json, 'id'),
      name = json['name'] as String,
      selected = json['selected'] as bool? ?? false;
  final int id;
  final String name;
  final bool selected;
}

class PlaceHours {
  PlaceHours.fromJson(Json json)
    : id = integer(json, 'id'),
      weekday = integer(json, 'weekday'),
      opensAt = (json['opens_at'] as String).substring(0, 5),
      closesAt = (json['closes_at'] as String).substring(0, 5);
  final int id, weekday;
  final String opensAt, closesAt;
}

class PlacePhoto {
  PlacePhoto.fromJson(Json json)
    : id = integer(json, 'id'),
      path = json['path'] as String,
      altText = json['alt_text'] as String? ?? '',
      isCover = json['is_cover'] as bool,
      sortOrder = integer(json, 'sort_order');
  final int id, sortOrder;
  final String path, altText;
  final bool isCover;
}
