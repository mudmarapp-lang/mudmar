import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/favorite_model.dart';

class FavoritesRemoteDataSource {
  final DioClient _dioClient;

  FavoritesRemoteDataSource(this._dioClient);

  Future<List<FavoriteModel>> getFavorites({int page = 1, int limit = 10}) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.favorites,
      queryParameters: {'page': page, 'limit': limit},
    );
    final data = response.data['favorites'] as List;
    return data.map((json) => FavoriteModel.fromJson(json)).toList();
  }

  Future<bool> getFavoriteStatus(String listingId) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.favoritesStatus,
      queryParameters: {'listing': listingId},
    );
    return response.data['favorited'] ?? false;
  }

  Future<void> addFavorite(String listingId) async {
    await _dioClient.dio.post(
      ApiEndpoints.favorites,
      data: {'listing': listingId},
    );
  }

  Future<void> removeFavorite(String listingId) async {
    await _dioClient.dio.delete(
      ApiEndpoints.favorites,
      queryParameters: {'listing': listingId},
    );
  }
}
