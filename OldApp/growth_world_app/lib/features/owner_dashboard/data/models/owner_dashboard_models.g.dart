// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'owner_dashboard_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$OwnerOverviewModelImpl _$$OwnerOverviewModelImplFromJson(
  Map<String, dynamic> json,
) => _$OwnerOverviewModelImpl(
  totalViews: (json['totalViews'] as num?)?.toInt() ?? 0,
  totalContactClicks: (json['totalContactClicks'] as num?)?.toInt() ?? 0,
  activeListings: (json['activeListings'] as num?)?.toInt() ?? 0,
  totalListings: (json['totalListings'] as num?)?.toInt() ?? 0,
  avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0.0,
  pendingReviews: (json['pendingReviews'] as num?)?.toInt() ?? 0,
  viewsThisMonth: (json['viewsThisMonth'] as num?)?.toInt() ?? 0,
  viewsChangePercent: (json['viewsChangePercent'] as num?)?.toDouble(),
);

Map<String, dynamic> _$$OwnerOverviewModelImplToJson(
  _$OwnerOverviewModelImpl instance,
) => <String, dynamic>{
  'totalViews': instance.totalViews,
  'totalContactClicks': instance.totalContactClicks,
  'activeListings': instance.activeListings,
  'totalListings': instance.totalListings,
  'avgRating': instance.avgRating,
  'pendingReviews': instance.pendingReviews,
  'viewsThisMonth': instance.viewsThisMonth,
  'viewsChangePercent': instance.viewsChangePercent,
};

_$OwnerListingCategoryModelImpl _$$OwnerListingCategoryModelImplFromJson(
  Map<String, dynamic> json,
) => _$OwnerListingCategoryModelImpl(
  slug: json['slug'] as String,
  name: json['name'] as Map<String, dynamic>,
);

Map<String, dynamic> _$$OwnerListingCategoryModelImplToJson(
  _$OwnerListingCategoryModelImpl instance,
) => <String, dynamic>{'slug': instance.slug, 'name': instance.name};

_$OwnerListingRowModelImpl _$$OwnerListingRowModelImplFromJson(
  Map<String, dynamic> json,
) => _$OwnerListingRowModelImpl(
  id: json['_id'] as String,
  slug: json['slug'] as String,
  name: json['name'] as Map<String, dynamic>,
  status: json['status'] as String,
  createdAt: json['createdAt'] as String,
  updatedAt: json['updatedAt'] as String,
  rejectionReason: json['rejectionReason'] as Map<String, dynamic>?,
  category: json['category'] == null
      ? null
      : OwnerListingCategoryModel.fromJson(
          json['category'] as Map<String, dynamic>,
        ),
  thumbnailUrl: json['thumbnailUrl'] as String?,
);

Map<String, dynamic> _$$OwnerListingRowModelImplToJson(
  _$OwnerListingRowModelImpl instance,
) => <String, dynamic>{
  '_id': instance.id,
  'slug': instance.slug,
  'name': instance.name,
  'status': instance.status,
  'createdAt': instance.createdAt,
  'updatedAt': instance.updatedAt,
  'rejectionReason': instance.rejectionReason,
  'category': instance.category,
  'thumbnailUrl': instance.thumbnailUrl,
};
