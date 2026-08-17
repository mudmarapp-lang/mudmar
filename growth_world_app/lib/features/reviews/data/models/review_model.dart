import 'package:equatable/equatable.dart';

class ReviewModel extends Equatable {
  final String id;
  final ReviewUser user;
  final ReviewRating rating;
  final String title;
  final String content;
  final DateTime visitDate;
  final String visitType;
  final List<String> images;
  final OwnerReply? ownerReply;
  final bool isFlagged;
  final String status;
  final DateTime createdAt;
  final ListingInfo? listingInfo;

  const ReviewModel({
    required this.id,
    required this.user,
    required this.rating,
    required this.title,
    required this.content,
    required this.visitDate,
    required this.visitType,
    required this.images,
    this.ownerReply,
    required this.isFlagged,
    required this.status,
    required this.createdAt,
    this.listingInfo,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['_id'] ?? '',
      user: ReviewUser.fromJson(json['user'] ?? {}),
      rating: ReviewRating.fromJson(json['rating'] ?? {}),
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      visitDate: DateTime.tryParse(json['visitDate'] ?? '') ?? DateTime.now(),
      visitType: json['visitType'] ?? 'individual',
      images: (json['images'] as List?)?.map((e) => e['url'] as String).toList() ?? [],
      ownerReply: json['ownerReply'] != null ? OwnerReply.fromJson(json['ownerReply']) : null,
      isFlagged: json['ownerFlag'] != null,
      status: json['status'] ?? 'pending',
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      listingInfo: json['listingInfo'] != null ? ListingInfo.fromJson(json['listingInfo']) : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        user,
        rating,
        title,
        content,
        visitDate,
        visitType,
        images,
        ownerReply,
        isFlagged,
        status,
        createdAt,
        listingInfo,
      ];
}

class ReviewUser extends Equatable {
  final String id;
  final String firstName;
  final String lastName;
  final String? avatar;

  const ReviewUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.avatar,
  });

  factory ReviewUser.fromJson(Map<String, dynamic> json) {
    return ReviewUser(
      id: json['_id'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      avatar: json['avatar'],
    );
  }

  @override
  List<Object?> get props => [id, firstName, lastName, avatar];
}

class ReviewRating extends Equatable {
  final double overall;
  final double staff;
  final double cleanliness;
  final double facilities;
  final double value;

  const ReviewRating({
    required this.overall,
    required this.staff,
    required this.cleanliness,
    required this.facilities,
    required this.value,
  });

  factory ReviewRating.fromJson(Map<String, dynamic> json) {
    return ReviewRating(
      overall: (json['overall'] as num?)?.toDouble() ?? 0.0,
      staff: (json['staff'] as num?)?.toDouble() ?? 0.0,
      cleanliness: (json['cleanliness'] as num?)?.toDouble() ?? 0.0,
      facilities: (json['facilities'] as num?)?.toDouble() ?? 0.0,
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [overall, staff, cleanliness, facilities, value];
}

class OwnerReply extends Equatable {
  final String content;
  final DateTime repliedAt;

  const OwnerReply({
    required this.content,
    required this.repliedAt,
  });

  factory OwnerReply.fromJson(Map<String, dynamic> json) {
    return OwnerReply(
      content: json['content'] ?? '',
      repliedAt: DateTime.tryParse(json['repliedAt'] ?? '') ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [content, repliedAt];
}

class ListingInfo extends Equatable {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;

  const ListingInfo({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
  });

  factory ListingInfo.fromJson(Map<String, dynamic> json) {
    final nameMap = json['name'] as Map<String, dynamic>? ?? {};
    return ListingInfo(
      id: json['_id'] ?? '',
      slug: json['slug'] ?? '',
      nameAr: nameMap['ar'] ?? '',
      nameEn: nameMap['en'] ?? '',
    );
  }
  
  String getName(String locale) => locale == 'ar' ? nameAr : nameEn;

  @override
  List<Object?> get props => [id, slug, nameAr, nameEn];
}
