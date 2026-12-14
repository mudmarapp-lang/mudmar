import '../datasources/reviews_remote_datasource.dart';
import '../models/create_review_request.dart';
import '../models/review_model.dart';

class ReviewsRepository {
  final ReviewsRemoteDataSource _remoteDataSource;

  ReviewsRepository(this._remoteDataSource);

  Future<({List<ReviewModel> reviews, int total})> getReviewsForListing(
      String listingId,
      {int page = 1}) async {
    return await _remoteDataSource.getReviewsForListing(listingId, page: page);
  }

  Future<ReviewModel> createReview(CreateReviewRequest request) async {
    return await _remoteDataSource.createReview(request);
  }

  Future<({List<ReviewModel> reviews, int total})> getReviewsForOwner({
    int page = 1,
  }) async {
    return await _remoteDataSource.getReviewsForOwner(page: page);
  }

  Future<void> replyToReview(String reviewId, String content) async {
    return await _remoteDataSource.replyToReview(reviewId, content);
  }

  Future<void> flagReview(String reviewId, String reason) async {
    return await _remoteDataSource.flagReview(reviewId, reason);
  }
}
