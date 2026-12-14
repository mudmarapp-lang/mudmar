import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/subscription_model.dart';

class SubscriptionsRemoteDataSource {
  final DioClient _dioClient;

  SubscriptionsRemoteDataSource(this._dioClient);

  Future<List<SubscriptionModel>> getMySubscriptions({int page = 1, int limit = 10}) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.mySubscriptions,
      queryParameters: {'page': page, 'limit': limit},
    );
    final data = response.data['subscriptions'] as List;
    return data.map((json) => SubscriptionModel.fromJson(json)).toList();
  }

  Future<SubscriptionModel> createSubscription({
    required String listingSlug,
    required String packageId,
    required String paymentMethod,
    String? notes,
  }) async {
    final response = await _dioClient.dio.post(
      ApiEndpoints.subscriptions,
      data: {
        'listingSlug': listingSlug,
        'packageId': packageId,
        'paymentMethod': paymentMethod,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    return SubscriptionModel.fromJson(response.data['subscription']);
  }

  Future<List<SubscriptionModel>> getPendingSubscriptions({String? listingId}) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.subscriptionsPending,
      queryParameters: listingId != null ? {'listingId': listingId} : null,
    );
    final data = response.data['subscriptions'] as List;
    return data.map((json) => SubscriptionModel.fromJson(json)).toList();
  }

  Future<SubscriptionModel> activateSubscription(String subscriptionId) async {
    final response = await _dioClient.dio.patch(
      ApiEndpoints.subscriptionsActivate,
      data: {'subscriptionId': subscriptionId},
    );
    return SubscriptionModel.fromJson(response.data['subscription']);
  }

  Future<void> rejectSubscription(String subscriptionId) async {
    await _dioClient.dio.patch(
      ApiEndpoints.subscriptionsReject,
      data: {'subscriptionId': subscriptionId},
    );
  }

  Future<Map<String, dynamic>> verifyAccessCode({
    required String accessCode,
    String? listingId,
  }) async {
    final response = await _dioClient.dio.post(
      ApiEndpoints.subscriptionsVerify,
      data: {
        'accessCode': accessCode,
        if (listingId != null) 'listingId': listingId,
      },
    );
    return response.data;
  }
}
