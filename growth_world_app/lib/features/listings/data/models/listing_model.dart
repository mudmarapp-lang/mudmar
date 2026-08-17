import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/listing_entity.dart';

class ListingModel extends ListingEntity {
  ListingModel({
    required super.id,
    required super.categoryId,
    required super.name,
    required super.description,
    required super.shortDescription,
    super.slug,
    required super.status,
    required super.isFeatured,
    required super.isPremium,
    required super.isVerified,
    required super.averageRating,
    super.mainImageUrl,
    super.logoUrl,
    super.startingPrice,
    super.ownerId,
    super.whatsappNumber,
    super.discountPercentage,
    super.amenities,
    super.images,
    super.location,
    super.packages,
    super.branches,
    super.totalReviews,
    super.is24Hours,
    super.ratingBreakdown,
    super.totalBranchCount,
  });

  factory ListingModel.fromJson(Map<String, dynamic> json, [String locale = 'ar']) {
    final jsonWithId = Map<String, dynamic>.from(json);
    
    // Resolve ID
    String resolvedId = jsonWithId['id']?.toString() ?? jsonWithId['_id']?.toString() ?? '';
    
    // Flatten category ID
    String resolvedCategoryId = '';
    if (jsonWithId['category'] is Map) {
       resolvedCategoryId = jsonWithId['category']['_id']?.toString() ?? jsonWithId['category']['id']?.toString() ?? '';
    } else if (jsonWithId['category'] is String) {
       resolvedCategoryId = jsonWithId['category'];
    }
    
    // Localized Strings
    String resolvedName = _extractLocalizedString(jsonWithId['name'], locale);
    String resolvedDescription = _extractLocalizedString(jsonWithId['description'], locale);
    String resolvedShortDescription = _extractLocalizedString(jsonWithId['shortDescription'], locale);
    
    // Primitives
    double resolvedAverageRating = (jsonWithId['averageRating'] as num?)?.toDouble() ?? 0.0;
    int resolvedTotalReviews = (jsonWithId['totalReviews'] as num?)?.toInt() ?? 0;
    bool resolvedIs24Hours = jsonWithId['is24Hours'] == true;
    String resolvedStatus = jsonWithId['status']?.toString() ?? 'active';
    bool resolvedIsFeatured = jsonWithId['isFeatured'] == true;
    bool resolvedIsPremium = jsonWithId['isPremium'] == true;
    bool resolvedIsVerified = jsonWithId['isVerified'] == true;
    int? resolvedDiscountPercentage = (jsonWithId['discountPercentage'] as num?)?.toInt();
    int resolvedTotalBranchCount = (jsonWithId['totalBranchCount'] as num?)?.toInt() ?? 1;
    String? resolvedSlug = jsonWithId['slug']?.toString();
    
    // Resolve owner ID (can be populated object or string ID)
    String? resolvedOwnerId;
    if (jsonWithId['owner'] is Map) {
      resolvedOwnerId = jsonWithId['owner']['_id']?.toString() ?? jsonWithId['owner']['id']?.toString();
    } else if (jsonWithId['owner'] is String) {
      resolvedOwnerId = jsonWithId['owner'];
    }
    
    String? _resolveUrl(String? rawUrl) {
      if (rawUrl == null || rawUrl.isEmpty) return null;
      if (rawUrl.startsWith('/')) {
        return '${ApiEndpoints.socketUrl}$rawUrl';
      }
      return rawUrl;
    }

    String? resolvedLogoUrl = _resolveUrl(jsonWithId['logoUrl']?.toString() ?? jsonWithId['logo']?.toString());

    // Contact
    String? resolvedWhatsapp;
    if (jsonWithId['contact'] is Map) {
      resolvedWhatsapp = jsonWithId['contact']['whatsapp']?.toString();
    }

    // Amenities
    List<String> resolvedAmenities = [];
    if (jsonWithId['amenities'] is List) {
      resolvedAmenities = (jsonWithId['amenities'] as List).map((e) => e.toString()).toList();
    }

    // Images
    List<ListingImage> resolvedImages = [];
    String? resolvedMainImageUrl = _resolveUrl(jsonWithId['mainImageUrl']?.toString());
    if (jsonWithId['images'] is List) {
      final imagesList = jsonWithId['images'] as List;
      for (var img in imagesList) {
        if (img is Map<String, dynamic>) {
          resolvedImages.add(ListingImage(
            id: img['_id']?.toString() ?? img['id']?.toString() ?? '',
            url: _resolveUrl(img['url']?.toString()) ?? '',
            isMain: img['isMain'] == true,
            alt: _extractLocalizedString(img['alt'], locale),
          ));
        }
      }
      if (resolvedImages.isNotEmpty) {
        final mainImage = resolvedImages.firstWhere((img) => img.isMain, orElse: () => resolvedImages.first);
        resolvedMainImageUrl = mainImage.url;
      }
    }

    // Location
    ListingLocation? resolvedLocation;
    if (jsonWithId['location'] is Map<String, dynamic>) {
      final loc = jsonWithId['location'] as Map<String, dynamic>;
      double? lat;
      double? lng;
      if (loc['coordinates'] is Map<String, dynamic>) {
        final coords = loc['coordinates'] as Map<String, dynamic>;
        if (coords['coordinates'] is List && (coords['coordinates'] as List).length >= 2) {
          final list = coords['coordinates'] as List;
          lng = (list[0] as num?)?.toDouble();
          lat = (list[1] as num?)?.toDouble();
        }
      }
      resolvedLocation = ListingLocation(
        address: _extractLocalizedString(loc['address'], locale),
        city: _extractLocalizedString(loc['city'], locale),
        district: _extractLocalizedString(loc['district'], locale),
        googleMapsUrl: loc['googleMapsUrl']?.toString(),
        lat: lat,
        lng: lng,
      );
    }

    // Packages
    List<ListingPackage> resolvedPackages = [];
    double? resolvedStartingPrice;
    if (jsonWithId['packages'] is List) {
      final packagesList = jsonWithId['packages'] as List;
      double minPrice = double.infinity;
      for (var pkg in packagesList) {
        if (pkg is Map<String, dynamic>) {
          final price = (pkg['price'] as num?)?.toDouble() ?? 0.0;
          if (price > 0 && price < minPrice) minPrice = price;

          List<String> features = [];
          if (pkg['features'] is List) {
            features = (pkg['features'] as List).map((e) => _extractLocalizedString(e, locale)).toList();
          }

          resolvedPackages.add(ListingPackage(
            id: pkg['_id']?.toString() ?? pkg['id']?.toString() ?? '',
            name: _extractLocalizedString(pkg['name'], locale),
            description: _extractLocalizedString(pkg['description'], locale),
            price: price,
            currency: pkg['currency']?.toString() ?? 'SAR',
            duration: pkg['duration']?.toString() ?? 'month',
            features: features,
            isPopular: pkg['isPopular'] == true,
            isActive: pkg['isActive'] == true,
          ));
        }
      }
      if (minPrice != double.infinity) {
        resolvedStartingPrice = minPrice;
      }
    }

    // Rating Breakdown
    Map<String, int> resolvedRatingBreakdown = {};
    if (jsonWithId['ratingBreakdown'] is Map<String, dynamic>) {
      final breakdown = jsonWithId['ratingBreakdown'] as Map<String, dynamic>;
      resolvedRatingBreakdown = breakdown.map((key, value) => MapEntry(key, (value as num?)?.toInt() ?? 0));
    }

    // Branches
    List<ListingBranch> resolvedBranches = [];
    if (jsonWithId['branches'] is List) {
      final branchesList = jsonWithId['branches'] as List;
      for (var br in branchesList) {
        if (br is Map<String, dynamic>) {
          double? lat;
          double? lng;
          if (br['coordinates'] is Map<String, dynamic>) {
            final coords = br['coordinates'] as Map<String, dynamic>;
            if (coords['coordinates'] is List && (coords['coordinates'] as List).length >= 2) {
              final list = coords['coordinates'] as List;
              lng = (list[0] as num?)?.toDouble();
              lat = (list[1] as num?)?.toDouble();
            }
          }
          resolvedBranches.add(ListingBranch(
            id: br['_id']?.toString() ?? br['id']?.toString() ?? '',
            name: _extractLocalizedString(br['name'], locale),
            address: _extractLocalizedString(br['address'], locale),
            city: _extractLocalizedString(br['city'], locale),
            district: _extractLocalizedString(br['district'], locale),
            googleMapsUrl: br['googleMapsUrl']?.toString(),
            lat: lat,
            lng: lng,
            phone: br['phone']?.toString(),
            whatsapp: br['whatsapp']?.toString(),
            isMain: br['isMain'] == true,
            is24Hours: br['is24Hours'] == true,
          ));
        }
      }
    }

    return ListingModel(
      id: resolvedId,
      categoryId: resolvedCategoryId,
      name: resolvedName,
      description: resolvedDescription,
      shortDescription: resolvedShortDescription,
      slug: resolvedSlug,
      status: resolvedStatus,
      isFeatured: resolvedIsFeatured,
      isPremium: resolvedIsPremium,
      isVerified: resolvedIsVerified,
      averageRating: resolvedAverageRating,
      mainImageUrl: resolvedMainImageUrl,
      logoUrl: resolvedLogoUrl,
      startingPrice: resolvedStartingPrice,
      ownerId: resolvedOwnerId,
      whatsappNumber: resolvedWhatsapp,
      discountPercentage: resolvedDiscountPercentage,
      amenities: resolvedAmenities,
      images: resolvedImages,
      location: resolvedLocation,
      packages: resolvedPackages,
      branches: resolvedBranches,
      totalReviews: resolvedTotalReviews,
      is24Hours: resolvedIs24Hours,
      ratingBreakdown: resolvedRatingBreakdown,
      totalBranchCount: resolvedTotalBranchCount,
    );
  }

  static String _extractLocalizedString(dynamic value, String locale) {
    if (value is Map) {
      return (value[locale] ?? value['ar'] ?? value['en'] ?? '').toString();
    } else if (value != null) {
      return value.toString();
    }
    return '';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoryId': categoryId,
      'name': name,
      'description': description,
      'shortDescription': shortDescription,
      'slug': slug,
      'status': status,
      'isFeatured': isFeatured,
      'isPremium': isPremium,
      'isVerified': isVerified,
      'averageRating': averageRating,
      'mainImageUrl': mainImageUrl,
      'startingPrice': startingPrice,
      'discountPercentage': discountPercentage,
      // The other nested items are skipped here as toJson is usually for simple caching or POST requests,
      // but they can be fully mapped if needed in the future.
    };
  }
}
