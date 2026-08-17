import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/usecases/get_nearby_listings_usecase.dart';

final nearbyListingsProvider = StateNotifierProvider<NearbyListingsController, AsyncValue<List<ListingEntity>>>((ref) {
  return NearbyListingsController(
    getNearbyListingsUseCase: ref.watch(getNearbyListingsUseCaseProvider),
  );
});

class NearbyListingsController extends StateNotifier<AsyncValue<List<ListingEntity>>> {
  final GetNearbyListingsUseCase _getNearbyListingsUseCase;

  NearbyListingsController({
    required GetNearbyListingsUseCase getNearbyListingsUseCase,
  })  : _getNearbyListingsUseCase = getNearbyListingsUseCase,
        super(const AsyncValue.loading());

  Future<void> fetchNearbyListings({required double lat, required double lng, double maxKm = 10, int limit = 20}) async {
    state = const AsyncValue.loading();
    final result = await _getNearbyListingsUseCase(GetNearbyListingsParams(
      lat: lat,
      lng: lng,
      maxKm: maxKm,
      limit: limit,
    ));
    result.fold(
      (failure) => state = AsyncValue.error(failure.message, StackTrace.current),
      (listings) => state = AsyncValue.data(listings),
    );
  }
}
