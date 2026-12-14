import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/owner_dashboard_repository.dart';

class PackageDraft {
  String nameAr = '';
  String nameEn = '';
  String descAr = '';
  String descEn = '';
  double price = 0;
  String duration = 'month'; // 'day', 'week', 'month', 'quarter', 'year'
  List<String> featuresAr = [];
  List<String> featuresEn = [];
  bool isPopular = false;
}

class DayHours {
  bool isOpen;
  String open;
  String close;
  DayHours({this.isOpen = false, this.open = '09:00', this.close = '21:00'});

  DayHours clone() => DayHours(isOpen: isOpen, open: open, close: close);

  Map<String, dynamic> toJson() => {
    'isOpen': isOpen,
    'open': open,
    'close': close,
  };
  
  factory DayHours.fromJson(Map<String, dynamic> json) => DayHours(
    isOpen: json['isOpen'] ?? false,
    open: json['open'] ?? '09:00',
    close: json['close'] ?? '21:00',
  );
}

class OperatingHours {
  DayHours sunday = DayHours();
  DayHours monday = DayHours();
  DayHours tuesday = DayHours();
  DayHours wednesday = DayHours();
  DayHours thursday = DayHours();
  DayHours friday = DayHours();
  DayHours saturday = DayHours();
  
  OperatingHours();

  OperatingHours clone() {
    return OperatingHours()
      ..sunday = sunday.clone()
      ..monday = monday.clone()
      ..tuesday = tuesday.clone()
      ..wednesday = wednesday.clone()
      ..thursday = thursday.clone()
      ..friday = friday.clone()
      ..saturday = saturday.clone();
  }

  Map<String, dynamic> toJson() => {
    'sunday': sunday.toJson(),
    'monday': monday.toJson(),
    'tuesday': tuesday.toJson(),
    'wednesday': wednesday.toJson(),
    'thursday': thursday.toJson(),
    'friday': friday.toJson(),
    'saturday': saturday.toJson(),
  };

  factory OperatingHours.fromJson(Map<String, dynamic> json) {
    final oh = OperatingHours();
    if (json['sunday'] != null) oh.sunday = DayHours.fromJson(json['sunday']);
    if (json['monday'] != null) oh.monday = DayHours.fromJson(json['monday']);
    if (json['tuesday'] != null) oh.tuesday = DayHours.fromJson(json['tuesday']);
    if (json['wednesday'] != null) oh.wednesday = DayHours.fromJson(json['wednesday']);
    if (json['thursday'] != null) oh.thursday = DayHours.fromJson(json['thursday']);
    if (json['friday'] != null) oh.friday = DayHours.fromJson(json['friday']);
    if (json['saturday'] != null) oh.saturday = DayHours.fromJson(json['saturday']);
    return oh;
  }
}

class AddListingFormState {
  // Step 1: Basics
  String? id; // if null, creating new. if set, updating existing.
  String nameAr = '';
  String nameEn = '';
  String shortDescAr = '';
  String shortDescEn = '';
  String descAr = '';
  String descEn = '';
  String categoryId = '';
  
  // Step 2: Location
  String addressAr = '';
  String addressEn = '';
  String cityAr = '';
  String cityEn = '';
  String districtAr = '';
  String districtEn = '';
  String googleMapsUrl = '';
  double? lat;
  double? lng;
  bool is24Hours = false;
  OperatingHours operatingHours = OperatingHours();

  // Step 3: Amenities
  List<String> amenities = [];
  
  // Step 4: Packages & Contact
  List<PackageDraft> packages = [];
  String phone = '';
  String whatsapp = '';
  
  AddListingFormState clone() {
    return AddListingFormState()
      ..id = id
      ..nameAr = nameAr
      ..nameEn = nameEn
      ..shortDescAr = shortDescAr
      ..shortDescEn = shortDescEn
      ..descAr = descAr
      ..descEn = descEn
      ..categoryId = categoryId
      ..addressAr = addressAr
      ..addressEn = addressEn
      ..cityAr = cityAr
      ..cityEn = cityEn
      ..districtAr = districtAr
      ..districtEn = districtEn
      ..googleMapsUrl = googleMapsUrl
      ..lat = lat
      ..lng = lng
      ..is24Hours = is24Hours
      ..operatingHours = operatingHours.clone()
      ..amenities = List.from(amenities)
      ..packages = List.from(packages)
      ..phone = phone
      ..whatsapp = whatsapp;
  }
}

class AddListingFormNotifier extends Notifier<AddListingFormState> {
  @override
  AddListingFormState build() {
    return AddListingFormState();
  }

  void updateState(AddListingFormState newState) {
    state = newState;
  }
  
  void reset() {
    state = AddListingFormState();
  }
  
  void loadListing(Map<String, dynamic> data) {
    final state = AddListingFormState();
    state.id = data['_id'];
    
    // Category
    if (data['category'] != null) {
      if (data['category'] is String) {
        state.categoryId = data['category'];
      } else if (data['category'] is Map) {
        state.categoryId = data['category']['_id'] ?? '';
      }
    }

    // Basics
    final name = data['name'] is Map ? data['name'] : {};
    state.nameAr = name['ar']?.toString() ?? '';
    state.nameEn = name['en']?.toString() ?? '';

    final shortDesc = data['shortDescription'] is Map ? data['shortDescription'] : {};
    state.shortDescAr = shortDesc['ar']?.toString() ?? '';
    state.shortDescEn = shortDesc['en']?.toString() ?? '';

    final desc = data['description'] is Map ? data['description'] : {};
    state.descAr = desc['ar']?.toString() ?? '';
    state.descEn = desc['en']?.toString() ?? '';

    // Location
    final location = data['location'] is Map ? data['location'] : {};
    final address = location['address'] is Map ? location['address'] : {};
    state.addressAr = address['ar']?.toString() ?? '';
    state.addressEn = address['en']?.toString() ?? '';
    
    final city = location['city'] is Map ? location['city'] : {};
    state.cityAr = city['ar']?.toString() ?? '';
    state.cityEn = city['en']?.toString() ?? '';
    
    final district = location['district'] is Map ? location['district'] : {};
    state.districtAr = district['ar']?.toString() ?? '';
    state.districtEn = district['en']?.toString() ?? '';
    
    state.googleMapsUrl = location['googleMapsUrl']?.toString() ?? '';
    
    if (location['coordinates'] is Map<String, dynamic>) {
      final coords = location['coordinates'] as Map<String, dynamic>;
      if (coords['coordinates'] is List && (coords['coordinates'] as List).length >= 2) {
        final list = coords['coordinates'] as List;
        state.lng = (list[0] as num?)?.toDouble();
        state.lat = (list[1] as num?)?.toDouble();
      }
    }

    // Contact
    final contact = data['contact'] is Map ? data['contact'] : {};
    state.phone = contact['phone']?.toString() ?? '';
    state.whatsapp = contact['whatsapp']?.toString() ?? '';

    // Amenities
    if (data['amenities'] is List) {
      state.amenities = (data['amenities'] as List).map((e) => e.toString()).toList();
    }

    // Hours
    state.is24Hours = data['is24Hours'] ?? false;
    if (data['operatingHours'] != null) {
      state.operatingHours = OperatingHours.fromJson(data['operatingHours']);
    }

    // Packages
    if (data['packages'] is List) {
      state.packages = (data['packages'] as List).map((pkg) {
        final p = pkg is Map ? pkg : {};
        final name = p['name'] is Map ? p['name'] : {};
        final desc = p['description'] is Map ? p['description'] : {};
        
        return PackageDraft()
          ..nameAr = name['ar']?.toString() ?? ''
          ..nameEn = name['en']?.toString() ?? ''
          ..descAr = desc['ar']?.toString() ?? ''
          ..descEn = desc['en']?.toString() ?? ''
          ..price = p['price'] is num ? (p['price'] as num).toDouble() : double.tryParse(p['price']?.toString() ?? '0') ?? 0.0
          ..duration = p['duration']?.toString() ?? 'month';
      }).toList();
    }

    this.state = state;
  }
  
  Future<String> submit(OwnerDashboardRepository repo) async {
    final payload = {
      'category': state.categoryId,
      'name': {
        'ar': state.nameAr,
        'en': state.nameEn,
      },
      'description': {
        'ar': state.descAr,
        'en': state.descEn,
      },
      'shortDescription': {
        'ar': state.shortDescAr,
        'en': state.shortDescEn,
      },
      'location': {
        'address': {
          'ar': state.addressAr,
          'en': state.addressEn,
        },
        'city': {
          'ar': state.cityAr,
          'en': state.cityEn,
        },
        'district': {
          'ar': state.districtAr,
          'en': state.districtEn,
        },
        'googleMapsUrl': state.googleMapsUrl,
        if (state.lat != null && state.lng != null)
          'coordinates': {
            'type': 'Point',
            'coordinates': [state.lng, state.lat],
          },
      },
      'contact': {
        'phone': state.phone,
        'whatsapp': state.whatsapp,
      },
      'amenities': state.amenities,
      'packages': state.packages.map((pkg) => {
        'name': {
          'ar': pkg.nameAr,
          'en': pkg.nameEn,
        },
        'description': {
          'ar': pkg.descAr,
          'en': pkg.descEn,
        },
        'price': pkg.price,
        'duration': pkg.duration,
      }).toList(),
      'is24Hours': state.is24Hours,
      'operatingHours': state.operatingHours.toJson(),
    };

    if (state.id != null && state.id!.isNotEmpty) {
      await repo.updateListing(state.id!, payload);
      return state.id!;
    } else {
      return await repo.createListing(payload);
    }
  }
}

final addListingFormProvider = NotifierProvider<AddListingFormNotifier, AddListingFormState>(
  AddListingFormNotifier.new,
);
