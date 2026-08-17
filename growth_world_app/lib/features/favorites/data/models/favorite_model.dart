import 'package:json_annotation/json_annotation.dart';
import '../../../../features/listings/data/models/listing_model.dart';
import '../../domain/entities/favorite_entity.dart';

class FavoriteModel extends FavoriteEntity {
  final ListingModel listingModel;

  FavoriteModel({
    required super.id,
    required this.listingModel,
  }) : super(listing: listingModel);

  factory FavoriteModel.fromJson(Map<String, dynamic> json) {
    return FavoriteModel(
      id: json['_id'] ?? json['id'] ?? '',
      listingModel: ListingModel.fromJson(json['listing'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'listing': listingModel.toJson(),
  };
}
