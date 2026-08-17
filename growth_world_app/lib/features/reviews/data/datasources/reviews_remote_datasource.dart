import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/create_review_request.dart';
import '../models/review_model.dart';

class ReviewsRemoteDataSource {
  final DioClient _dioClient;

  ReviewsRemoteDataSource(this._dioClient);

  Future<({List<ReviewModel> reviews, int total})> getReviewsForListing(
      String listingId,
      {int page = 1}) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.reviews,
      queryParameters: {'listing': listingId, 'page': page},
    );
    final data = response.data['reviews'] as List? ?? [];
    final total = response.data['total'] as int? ?? 0;
    return (
      reviews: data.map((e) => ReviewModel.fromJson(e)).toList(),
      total: total,
    );
  }

  Future<ReviewModel> createReview(CreateReviewRequest request) async {
    final response = await _dioClient.dio.post(
      ApiEndpoints.reviews,
      data: request.toJson(),
    );
    return ReviewModel.fromJson(response.data['review']);
  }

  Future<({List<ReviewModel> reviews, int total})> getReviewsForOwner({
    int page = 1,
  }) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.reviewsForOwner,
      queryParameters: {'page': page},
    );
    final data = response.data['reviews'] as List? ?? [];
    final total = response.data['total'] as int? ?? 0;
    return (
      reviews: data.map((e) => ReviewModel.fromJson(e)).toList(),
      total: total,
    );
  }

  Future<void> replyToReview(String reviewId, String content) async {
    await _dioClient.dio.patch(
      '${ApiEndpoints.reviews}/$reviewId/reply',
      data: {'content': content},
    );
  }

  Future<void> flagReview(String reviewId, String reason) async {
    await _dioClient.dio.patch(
      '${ApiEndpoints.reviews}/$reviewId/flag',
      data: {'reason': reason},
    );
  }
}
