import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/di/providers.dart';
import '../../data/datasources/reviews_remote_datasource.dart';
import '../../data/models/create_review_request.dart';
import '../../data/models/review_model.dart';
import '../../data/repositories/reviews_repository.dart';

final reviewsRemoteDataSourceProvider = Provider<ReviewsRemoteDataSource>((ref) {
  return ReviewsRemoteDataSource(ref.watch(dioClientProvider));
});

final reviewsRepositoryProvider = Provider<ReviewsRepository>((ref) {
  return ReviewsRepository(ref.watch(reviewsRemoteDataSourceProvider));
});

final reviewsForListingProvider = FutureProvider.family<List<ReviewModel>, String>((ref, listingId) async {
  final repo = ref.watch(reviewsRepositoryProvider);
  final res = await repo.getReviewsForListing(listingId, page: 1);
  return res.reviews;
});

final ownerReviewsProvider = FutureProvider.autoDispose<List<ReviewModel>>((ref) async {
  final repo = ref.watch(reviewsRepositoryProvider);
  final res = await repo.getReviewsForOwner(page: 1);
  return res.reviews;
});

class CreateReviewNotifier extends StateNotifier<AsyncValue<void>> {
  final ReviewsRepository _repository;

  CreateReviewNotifier(this._repository) : super(const AsyncData(null));

  Future<void> submitReview(CreateReviewRequest request) async {
    state = const AsyncLoading();
    try {
      await _repository.createReview(request);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final createReviewProvider = StateNotifierProvider<CreateReviewNotifier, AsyncValue<void>>((ref) {
  return CreateReviewNotifier(ref.watch(reviewsRepositoryProvider));
});

class OwnerReviewActionNotifier extends StateNotifier<AsyncValue<void>> {
  final ReviewsRepository _repository;

  OwnerReviewActionNotifier(this._repository) : super(const AsyncData(null));

  Future<void> replyToReview(String reviewId, String content) async {
    state = const AsyncLoading();
    try {
      await _repository.replyToReview(reviewId, content);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> flagReview(String reviewId, String reason) async {
    state = const AsyncLoading();
    try {
      await _repository.flagReview(reviewId, reason);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final ownerReviewActionProvider = StateNotifierProvider<OwnerReviewActionNotifier, AsyncValue<void>>((ref) {
  return OwnerReviewActionNotifier(ref.watch(reviewsRepositoryProvider));
});
