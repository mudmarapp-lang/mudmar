import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:Mudmar_app/core/di/providers.dart';
import 'package:Mudmar_app/features/owner_dashboard/data/models/owner_dashboard_models.dart';

final ownerDashboardRepositoryProvider = Provider<OwnerDashboardRepository>((
  ref,
) {
  return OwnerDashboardRepository(ref.watch(dioClientProvider).dio);
});

class OwnerDashboardRepository {
  final Dio _dio;

  OwnerDashboardRepository(this._dio);

  Future<OwnerOverviewModel> getOverview() async {
    final response = await _dio.get('/dashboard/overview');
    final data = response.data;
    if (data is Map<String, dynamic> && data['overview'] != null) {
      return OwnerOverviewModel.fromJson(
        data['overview'] as Map<String, dynamic>,
      );
    }
    return OwnerOverviewModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<OwnerListingRowModel>> getListings() async {
    final response = await _dio.get('/dashboard/owner/listings');
    // Backend likely returns an array or { listings: [...] }
    final data = response.data;
    if (data is List) {
      return data.map((e) => OwnerListingRowModel.fromJson(e)).toList();
    } else if (data is Map && data['listings'] != null) {
      return (data['listings'] as List)
          .map((e) => OwnerListingRowModel.fromJson(e))
          .toList();
    }
    return [];
  }

  Future<String> createListing(Map<String, dynamic> data) async {
    final response = await _dio.post('/listings', data: data);
    final responseData = response.data;
    // Assume response is { listing: { _id: '...' } } or just { _id: '...' }
    if (responseData is Map) {
      if (responseData['listing'] != null &&
          responseData['listing']['_id'] != null) {
        return responseData['listing']['_id'];
      }
      if (responseData['_id'] != null) {
        return responseData['_id'];
      }
    }
    throw Exception('Failed to retrieve listing ID from response');
  }

  Future<void> deleteListing(String id) async {
    await _dio.delete('/listings/$id');
  }

  Future<Map<String, dynamic>> getListingById(String id) async {
    final response = await _dio.get('/listings/$id');
    final data = response.data;
    if (data is Map<String, dynamic> && data['listing'] != null) {
      return data['listing'] as Map<String, dynamic>;
    }
    return data as Map<String, dynamic>;
  }

  Future<void> updateListing(String id, Map<String, dynamic> data) async {
    await _dio.put('/listings/$id', data: data);
  }

  Future<Map<String, dynamic>> uploadListingImage(XFile imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: imageFile.name),
      'altAr': 'صورة',
      'altEn': 'Image',
    });
    final response = await _dio.post('/uploads/listing-image', data: formData);
    if (response.data is Map && response.data['image'] != null) {
      return response.data['image'] as Map<String, dynamic>;
    }
    throw Exception('Failed to upload image');
  }
}
