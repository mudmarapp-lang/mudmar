import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/di/providers.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/usecases/get_featured_listings_usecase.dart';

final getFeaturedListingsUseCaseProvider = Provider<GetFeaturedListingsUseCase>((ref) {
  return GetFeaturedListingsUseCase(ref.watch(listingsRepositoryProvider));
});

final featuredListingsProvider = FutureProvider<List<ListingEntity>>((ref) async {
  final usecase = ref.watch(getFeaturedListingsUseCaseProvider);
  final result = await usecase(const NoParams());
  
  return result.fold(
    (failure) => throw Exception(failure.message),
    (listings) => listings,
  );
});
