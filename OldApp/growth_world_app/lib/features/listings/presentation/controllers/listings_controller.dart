import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/usecases/get_listings_usecase.dart';

final listingsControllerProvider = StateNotifierProvider<ListingsController, AsyncValue<List<ListingEntity>>>((ref) {
  return ListingsController(
    getListingsUseCase: ref.watch(getListingsUseCaseProvider),
  );
});

class ListingsController extends StateNotifier<AsyncValue<List<ListingEntity>>> {
  final GetListingsUseCase _getListingsUseCase;

  ListingsController({
    required GetListingsUseCase getListingsUseCase,
  })  : _getListingsUseCase = getListingsUseCase,
        super(const AsyncValue.loading()) {
    fetchListings();
  }

  Future<void> fetchListings({String? query, String? category, String? sort, int? page, int? limit, bool isRefresh = false}) async {
    if (!isRefresh || state.value == null) {
      state = const AsyncValue.loading();
    }
    final result = await _getListingsUseCase(GetListingsParams(
      query: query,
      category: category,
      sort: sort,
      page: page,
      limit: limit,
    ));
    log("fetchListings result: ${result.toString()}",name: "ListingsController");
    result.fold(
      (failure) => state = AsyncValue.error(failure.message, StackTrace.current),
      (listings) => state = AsyncValue.data(listings),
    );
  }
}
