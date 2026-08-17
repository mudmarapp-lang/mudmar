import 'dart:developer';

import '../../../../core/network/dio_client.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../models/listing_model.dart';

class ListingsRemoteDataSource {
  final DioClient _dioClient;
  final String locale;

  ListingsRemoteDataSource(this._dioClient, {this.locale = 'ar'});

  Future<List<ListingModel>> getListings({String? query, String? category, String? sort, int? page, int? limit}) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.listings,
      queryParameters: {
        if (query != null) 'search': query,
        if (category != null) 'category': category,
        if (sort != null) 'sort': sort,
        if (page != null) 'page': page,
        if (limit != null) 'limit': limit,
      },
    );
    log("[ListingsRemoteDataSource]: getListings response: ${response.data}",name: "ListingsRemoteDataSource");
    final List<dynamic> data = response.data['listings'] ?? response.data['data'] ?? [];
    return data.map((json) => ListingModel.fromJson(json, locale)).toList();
  }

  Future<ListingModel> getListingDetail(String slugOrId) async {
    final response = await _dioClient.dio.get('${ApiEndpoints.listings}/$slugOrId');
    final data = response.data['listing'] ?? response.data['data'];
    return ListingModel.fromJson(data, locale);
  }

  Future<List<ListingModel>> getFeaturedListings({int limit = 10}) async {
    final response = await _dioClient.dio.get(
      '${ApiEndpoints.listings}/featured',
      queryParameters: {'limit': limit},
    );
    final List<dynamic> data = response.data['listings'] ?? [];
    return data.map((json) => ListingModel.fromJson(json, locale)).toList();
  }

  Future<List<ListingModel>> getNearbyListings({required double lat, required double lng, int limit = 20, double maxKm = 10}) async {
    final response = await _dioClient.dio.get(
      '${ApiEndpoints.listings}/nearby',
      queryParameters: {
        'lat': lat,
        'lng': lng,
        'maxKm': maxKm,
        'limit': limit,
      },
    );
    final List<dynamic> data = response.data['listings'] ?? response.data['data'] ?? [];
    return data.map((json) => ListingModel.fromJson(json, locale)).toList();
  }
}
