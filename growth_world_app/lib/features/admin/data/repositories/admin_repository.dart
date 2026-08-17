import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/core/di/providers.dart';
import '../../../../core/network/dio_client.dart';
import '../datasources/admin_remote_datasource.dart';
import '../models/admin_models.dart';

class AdminRepository {
  final AdminRemoteDataSource _remoteDataSource;

  AdminRepository(this._remoteDataSource);

  Future<AdminOverviewModel> getOverview() => _remoteDataSource.getOverview();

  Future<Map<String, dynamic>> getUsers(
    int page,
    int limit, {
    String? search,
  }) => _remoteDataSource.getUsers(page, limit, search: search);

  Future<AdminUserModel> patchUser(String userId, Map<String, dynamic> data) =>
      _remoteDataSource.patchUser(userId, data);

  Future<Map<String, dynamic>> getListings(
    int page,
    int limit, {
    String? status,
    String? search,
  }) => _remoteDataSource.getListings(
    page,
    limit,
    status: status,
    search: search,
  );

  Future<void> patchListing(String id, Map<String, dynamic> data) =>
      _remoteDataSource.patchListing(id, data);

  Future<void> createListing(Map<String, dynamic> data) =>
      _remoteDataSource.createListing(data);

  Future<Map<String, dynamic>> getReviews(
    int page,
    int limit, {
    String? status,
    bool? flagged,
  }) => _remoteDataSource.getReviews(
    page,
    limit,
    status: status,
    flagged: flagged,
  );

  Future<void> patchReviewStatus(
    String id,
    String status, {
    Map<String, dynamic>? note,
  }) => _remoteDataSource.patchReviewStatus(id, status, note: note);

  Future<List<AdminCategoryRow>> getCategories() =>
      _remoteDataSource.getCategories();

  Future<void> createCategory(Map<String, dynamic> data) =>
      _remoteDataSource.createCategory(data);

  Future<void> updateCategory(String id, Map<String, dynamic> data) =>
      _remoteDataSource.updateCategory(id, data);

  Future<void> deleteCategory(String id) =>
      _remoteDataSource.deleteCategory(id);

  Future<AdminSettingsModel> getSettings() => _remoteDataSource.getSettings();

  Future<AdminSettingsModel> patchSettings(Map<String, dynamic> data) =>
      _remoteDataSource.patchSettings(data);

  Future<void> sendBroadcast(Map<String, dynamic> data) =>
      _remoteDataSource.sendBroadcast(data);

  Future<Map<String, dynamic>> getAuditLog(
    int page,
    int limit, {
    String? action,
  }) => _remoteDataSource.getAuditLog(page, limit, action: action);

  Future<Map<String, dynamic>> uploadListingImage(dynamic file) =>
      _remoteDataSource.uploadListingImage(file);

  Future<Map<String, dynamic>> getListingById(String id) =>
      _remoteDataSource.getListingById(id);
}

final adminRemoteDataSourceProvider = Provider<AdminRemoteDataSource>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return AdminRemoteDataSource(dioClient.dio);
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final dataSource = ref.watch(adminRemoteDataSourceProvider);
  return AdminRepository(dataSource);
});
