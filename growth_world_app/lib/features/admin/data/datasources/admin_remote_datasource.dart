import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';
import '../models/admin_models.dart';

class AdminRemoteDataSource {
  final Dio _dio;

  AdminRemoteDataSource(this._dio);

  Future<AdminOverviewModel> getOverview() async {
    final response = await _dio.get('/admin/overview');
    return AdminOverviewModel.fromJson(response.data['overview']);
  }

  Future<Map<String, dynamic>> getUsers(int page, int limit, {String? search}) async {
    final response = await _dio.get('/admin/users', queryParameters: {
      'page': page,
      'limit': limit,
      if (search != null && search.isNotEmpty) 'search': search,
    });
    return response.data;
  }

  Future<AdminUserModel> patchUser(String userId, Map<String, dynamic> data) async {
    final response = await _dio.patch('/admin/users/$userId', data: data);
    return AdminUserModel.fromJson(response.data['user']);
  }

  Future<Map<String, dynamic>> getListings(int page, int limit, {String? status, String? search}) async {
    final response = await _dio.get('/admin/listings', queryParameters: {
      'page': page,
      'limit': limit,
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.isNotEmpty) 'search': search,
    });
    return response.data;
  }

  Future<void> patchListing(String id, Map<String, dynamic> data) async {
    await _dio.patch('/admin/listings/$id', data: data);
  }

  Future<void> createListing(Map<String, dynamic> data) async {
    await _dio.post('/admin/listings', data: data);
  }

  Future<Map<String, dynamic>> getReviews(int page, int limit, {String? status, bool? flagged}) async {
    final response = await _dio.get('/admin/reviews', queryParameters: {
      'page': page,
      'limit': limit,
      if (status != null && status.isNotEmpty) 'status': status,
      if (flagged != null) 'flagged': flagged.toString(),
    });
    return response.data;
  }

  Future<void> patchReviewStatus(String id, String status, {Map<String, dynamic>? note}) async {
    final data = <String, dynamic>{'status': status};
    if (note != null) {
      data['moderationNote'] = note;
    }
    await _dio.patch('/admin/reviews/$id/status', data: data);
  }

  Future<List<AdminCategoryRow>> getCategories() async {
    final response = await _dio.get('/admin/categories');
    final list = response.data['categories'] as List;
    return list.map((e) => AdminCategoryRow.fromJson(e)).toList();
  }

  Future<void> createCategory(Map<String, dynamic> data) async {
    await _dio.post('/admin/categories', data: data);
  }

  Future<void> updateCategory(String id, Map<String, dynamic> data) async {
    await _dio.patch('/admin/categories/$id', data: data);
  }

  Future<void> deleteCategory(String id) async {
    await _dio.delete('/admin/categories/$id');
  }

  Future<AdminSettingsModel> getSettings() async {
    final response = await _dio.get('/admin/settings');
    return AdminSettingsModel.fromJson(response.data['settings']);
  }

  Future<AdminSettingsModel> patchSettings(Map<String, dynamic> data) async {
    final response = await _dio.patch('/admin/settings', data: data);
    return AdminSettingsModel.fromJson(response.data['settings']);
  }

  Future<void> sendBroadcast(Map<String, dynamic> data) async {
    await _dio.post('/admin/broadcast', data: data);
  }

  Future<Map<String, dynamic>> getAuditLog(int page, int limit, {String? action}) async {
    final response = await _dio.get('/admin/audit', queryParameters: {
      'page': page,
      'limit': limit,
      if (action != null && action.isNotEmpty) 'action': action,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> uploadListingImage(dynamic file) async {
    final bytes = await file.readAsBytes();
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: file.name),
      'altAr': 'صورة',
      'altEn': 'Image',
    });
    final response = await _dio.post('/uploads/listing-image', data: formData);
    if (response.data is Map && response.data['image'] != null) {
      return response.data['image'] as Map<String, dynamic>;
    }
    throw Exception('Failed to upload image');
  }

  Future<Map<String, dynamic>> getListingById(String id) async {
    final response = await _dio.get('/listings/$id');
    final data = response.data;
    if (data is Map<String, dynamic> && data['listing'] != null) {
      return data['listing'] as Map<String, dynamic>;
    }
    return data as Map<String, dynamic>;
  }
}
