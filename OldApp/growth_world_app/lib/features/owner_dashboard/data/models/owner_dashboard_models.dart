import 'package:freezed_annotation/freezed_annotation.dart';

part 'owner_dashboard_models.freezed.dart';
part 'owner_dashboard_models.g.dart';

@freezed
class OwnerOverviewModel with _$OwnerOverviewModel {
  const factory OwnerOverviewModel({
    @Default(0) int totalViews,
    @Default(0) int totalContactClicks,
    @Default(0) int activeListings,
    @Default(0) int totalListings,
    @Default(0.0) double avgRating,
    @Default(0) int pendingReviews,
    @Default(0) int viewsThisMonth,
    double? viewsChangePercent,
  }) = _OwnerOverviewModel;

  factory OwnerOverviewModel.fromJson(Map<String, dynamic> json) =>
      _$OwnerOverviewModelFromJson(json);
}

@freezed
class OwnerListingCategoryModel with _$OwnerListingCategoryModel {
  const factory OwnerListingCategoryModel({
    required String slug,
    required Map<String, dynamic> name,
  }) = _OwnerListingCategoryModel;

  factory OwnerListingCategoryModel.fromJson(Map<String, dynamic> json) =>
      _$OwnerListingCategoryModelFromJson(json);
}

@freezed
class OwnerListingRowModel with _$OwnerListingRowModel {
  const factory OwnerListingRowModel({
    @JsonKey(name: '_id') required String id,
    required String slug,
    required Map<String, dynamic> name,
    required String status,
    required String createdAt,
    required String updatedAt,
    Map<String, dynamic>? rejectionReason,
    OwnerListingCategoryModel? category,
    String? thumbnailUrl,
  }) = _OwnerListingRowModel;

  factory OwnerListingRowModel.fromJson(Map<String, dynamic> json) =>
      _$OwnerListingRowModelFromJson(json);
}
