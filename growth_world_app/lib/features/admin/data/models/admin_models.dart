class AdminOverviewModel {
  final int totalUsers;
  final int totalListings;
  final int pendingListings;
  final int totalReviews;
  final int pendingReviews;
  final int newUsersToday;
  final int newListingsToday;
  final int actionRequiredCount;
  final int pendingSubscriptions;
  final List<AdminPendingActionRow> pendingActionRows;

  AdminOverviewModel({
    required this.totalUsers,
    required this.totalListings,
    required this.pendingListings,
    required this.totalReviews,
    required this.pendingReviews,
    required this.pendingSubscriptions,
    required this.newUsersToday,
    required this.newListingsToday,
    required this.actionRequiredCount,
    required this.pendingActionRows,
  });

  factory AdminOverviewModel.fromJson(Map<String, dynamic> json) {
    return AdminOverviewModel(
      totalUsers: json['totalUsers'] ?? 0,
      totalListings: json['totalListings'] ?? 0,
      pendingListings: json['pendingListings'] ?? 0,
      totalReviews: json['totalReviews'] ?? 0,
      pendingReviews: json['pendingReviews'] ?? 0,
      pendingSubscriptions: json['pendingSubscriptions'] ?? 0,
      newUsersToday: json['newUsersToday'] ?? 0,
      newListingsToday: json['newListingsToday'] ?? 0,
      actionRequiredCount: json['actionRequiredCount'] ?? 0,
      pendingActionRows: (json['pendingActionRows'] as List<dynamic>?)
              ?.map((e) => AdminPendingActionRow.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class AdminPendingActionRow {
  final String id;
  final String type;
  final String titleAr;
  final String titleEn;
  final String subtitle;
  final String status;
  final DateTime createdAt;

  AdminPendingActionRow({
    required this.id,
    required this.type,
    required this.titleAr,
    required this.titleEn,
    required this.subtitle,
    required this.status,
    required this.createdAt,
  });

  factory AdminPendingActionRow.fromJson(Map<String, dynamic> json) {
    final title = json['title'] ?? {};
    return AdminPendingActionRow(
      id: json['id'] ?? '',
      type: json['type'] ?? '',
      titleAr: title['ar'] ?? '',
      titleEn: title['en'] ?? '',
      subtitle: json['subtitle'] ?? '',
      status: json['status'] ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class AdminUserModel {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final bool isActive;
  final bool isEmailVerified;
  final DateTime createdAt;

  AdminUserModel({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.isActive,
    required this.isEmailVerified,
    required this.createdAt,
  });

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    return AdminUserModel(
      id: json['_id'] ?? '',
      email: json['email'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      role: json['role'] ?? '',
      isActive: json['isActive'] ?? false,
      isEmailVerified: json['isEmailVerified'] ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class AdminListingRow {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String status;
  final String ownerEmail;
  final String categorySlug;
  final bool isFeatured;
  final bool isPremium;
  final bool isVerified;
  final DateTime createdAt;

  AdminListingRow({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.status,
    required this.ownerEmail,
    required this.categorySlug,
    required this.isFeatured,
    required this.isPremium,
    required this.isVerified,
    required this.createdAt,
  });

  factory AdminListingRow.fromJson(Map<String, dynamic> json) {
    final name = json['name'] ?? {};
    return AdminListingRow(
      id: json['_id'] ?? '',
      slug: json['slug'] ?? '',
      nameAr: name['ar'] ?? '',
      nameEn: name['en'] ?? '',
      status: json['status'] ?? '',
      ownerEmail: json['ownerEmail'] ?? '',
      categorySlug: json['categorySlug'] ?? '',
      isFeatured: json['isFeatured'] ?? false,
      isPremium: json['isPremium'] ?? false,
      isVerified: json['isVerified'] ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class AdminReviewRow {
  final String id;
  final String listingSlug;
  final String listingNameAr;
  final String listingNameEn;
  final String userEmail;
  final String title;
  final String status;
  final bool isFlagged;
  final DateTime createdAt;

  AdminReviewRow({
    required this.id,
    required this.listingSlug,
    required this.listingNameAr,
    required this.listingNameEn,
    required this.userEmail,
    required this.title,
    required this.status,
    required this.isFlagged,
    required this.createdAt,
  });

  factory AdminReviewRow.fromJson(Map<String, dynamic> json) {
    final name = json['listingName'] ?? {};
    return AdminReviewRow(
      id: json['_id'] ?? '',
      listingSlug: json['listingSlug'] ?? '',
      listingNameAr: name['ar'] ?? '',
      listingNameEn: name['en'] ?? '',
      userEmail: json['userEmail'] ?? '',
      title: json['title'] ?? '',
      status: json['status'] ?? '',
      isFlagged: json['isFlagged'] ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class AdminCategoryRow {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? image;
  final int order;
  final bool isActive;
  final int listingCount;

  AdminCategoryRow({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.image,
    required this.order,
    required this.isActive,
    required this.listingCount,
  });

  factory AdminCategoryRow.fromJson(Map<String, dynamic> json) {
    final name = json['name'] ?? {};
    return AdminCategoryRow(
      id: json['_id'] ?? '',
      slug: json['slug'] ?? '',
      nameAr: name['ar'] ?? '',
      nameEn: name['en'] ?? '',
      image: json['image'],
      order: json['order'] ?? 0,
      isActive: json['isActive'] ?? true,
      listingCount: json['listingCount'] ?? 0,
    );
  }
}

class AdminSettingsModel {
  final bool maintenanceMode;
  final bool allowRegistration;
  final bool reviewsRequireModeration;
  final String defaultLanguage;
  final String? bannerAr;
  final String? bannerEn;
  final bool paymentsEnabled;
  final bool cashOnArrivalEnabled;
  final bool whatsappEnabled;
  final bool onlineEnabled;

  AdminSettingsModel({
    required this.maintenanceMode,
    required this.allowRegistration,
    required this.reviewsRequireModeration,
    required this.defaultLanguage,
    this.bannerAr,
    this.bannerEn,
    required this.paymentsEnabled,
    required this.cashOnArrivalEnabled,
    required this.whatsappEnabled,
    required this.onlineEnabled,
  });

  factory AdminSettingsModel.fromJson(Map<String, dynamic> json) {
    final banner = json['announcementBanner'];
    return AdminSettingsModel(
      maintenanceMode: json['maintenanceMode'] ?? false,
      allowRegistration: json['allowRegistration'] ?? true,
      reviewsRequireModeration: json['reviewsRequireModeration'] ?? true,
      defaultLanguage: json['defaultLanguage'] ?? 'ar',
      bannerAr: banner?['ar'],
      bannerEn: banner?['en'],
      paymentsEnabled: json['paymentsEnabled'] ?? true,
      cashOnArrivalEnabled: json['paymentMethods']?['cashOnArrival'] ?? true,
      whatsappEnabled: json['paymentMethods']?['whatsapp'] ?? true,
      onlineEnabled: json['paymentMethods']?['online'] ?? false,
    );
  }
}

class AdminAuditRow {
  final String id;
  final String actorId;
  final String action;
  final String targetType;
  final String targetId;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  AdminAuditRow({
    required this.id,
    required this.actorId,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.metadata,
    required this.createdAt,
  });

  factory AdminAuditRow.fromJson(Map<String, dynamic> json) {
    return AdminAuditRow(
      id: json['_id'] ?? '',
      actorId: json['actorId'] ?? '',
      action: json['action'] ?? '',
      targetType: json['targetType'] ?? '',
      targetId: json['targetId'] ?? '',
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}
