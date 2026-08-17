import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/usecases/get_listing_detail_usecase.dart';

final listingDetailControllerProvider = StateNotifierProvider.family<ListingDetailController, AsyncValue<ListingEntity>, String>((ref, slugOrId) {
  log("[listingDetailControllerProvider]: $slugOrId");
  return ListingDetailController(
    slugOrId: slugOrId,
    getListingDetailUseCase: ref.watch(getListingDetailUseCaseProvider),
  );
});

class ListingDetailController extends StateNotifier<AsyncValue<ListingEntity>> {
  final String slugOrId;
  final GetListingDetailUseCase _getListingDetailUseCase;

  ListingDetailController({
    required this.slugOrId,
    required GetListingDetailUseCase getListingDetailUseCase,
  })  : _getListingDetailUseCase = getListingDetailUseCase,
        super(const AsyncValue.loading()) {
    fetchDetail();
  }

  Future<void> fetchDetail() async {
    state = const AsyncValue.loading();
    try {
      final result = await _getListingDetailUseCase(slugOrId);
      
      result.fold(
        (failure) => state = AsyncValue.error(failure.message, StackTrace.current),
        (listing) => state = AsyncValue.data(listing),
      );
    } catch (e, st) {
      log("Error fetching detail: $e", error: e, stackTrace: st);
      state = AsyncValue.error(e, st);
    }
  }
}
