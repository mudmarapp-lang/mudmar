class ListingEntity {
  final String id;
  final String categoryId;
  final String name;
  final String description;
  final String shortDescription;
  final String? slug;
  final String status;
  final bool isFeatured;
  final bool isPremium;
  final bool isVerified;
  final double averageRating;
  final String? mainImageUrl;
  final String? logoUrl;
  final double? startingPrice;
  final String? ownerId;
  final String? whatsappNumber;
  final int? discountPercentage;

  // New fields
  final List<String> amenities;
  final List<ListingImage> images;
  final ListingLocation? location;
  final List<ListingPackage> packages;
  final List<ListingBranch> branches;
  final int totalReviews;
  final bool is24Hours;
  final Map<String, int> ratingBreakdown;
  final int totalBranchCount;
  
  ListingEntity({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.shortDescription,
    this.slug,
    required this.status,
    required this.isFeatured,
    required this.isPremium,
    required this.isVerified,
    required this.averageRating,
    this.mainImageUrl,
    this.logoUrl,
    this.startingPrice,
    this.ownerId,
    this.whatsappNumber,
    this.discountPercentage,
    this.amenities = const [],
    this.images = const [],
    this.location,
    this.packages = const [],
    this.branches = const [],
    this.totalReviews = 0,
    this.is24Hours = false,
    this.ratingBreakdown = const {},
    this.totalBranchCount = 1,
  });
}

class ListingImage {
  final String id;
  final String url;
  final bool isMain;
  final String alt;

  ListingImage({
    required this.id,
    required this.url,
    required this.isMain,
    required this.alt,
  });
}

class ListingLocation {
  final String address;
  final String city;
  final String district;
  final String? googleMapsUrl;
  final double? lat;
  final double? lng;

  ListingLocation({
    required this.address,
    required this.city,
    required this.district,
    this.googleMapsUrl,
    this.lat,
    this.lng,
  });
}

class ListingPackage {
  final String id;
  final String name;
  final String description;
  final double price;
  final String currency;
  final String duration;
  final List<String> features;
  final bool isPopular;
  final bool isActive;

  ListingPackage({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.currency,
    required this.duration,
    required this.features,
    required this.isPopular,
    required this.isActive,
  });
}

class ListingBranch {
  final String id;
  final String name;
  final String address;
  final String city;
  final String district;
  final String? googleMapsUrl;
  final double? lat;
  final double? lng;
  final String? phone;
  final String? whatsapp;
  final bool isMain;
  final bool is24Hours;

  ListingBranch({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.district,
    this.googleMapsUrl,
    this.lat,
    this.lng,
    this.phone,
    this.whatsapp,
    required this.isMain,
    required this.is24Hours,
  });
}
