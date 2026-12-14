import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/usecases/get_listings_usecase.dart';

final getListingsUseCaseProvider = Provider<GetListingsUseCase>((ref) {
  return GetListingsUseCase(ref.watch(listingsRepositoryProvider));
});

final mostSearchedListingsProvider = FutureProvider<List<ListingEntity>>((ref) async {
  final usecase = ref.watch(getListingsUseCaseProvider);
  final result = await usecase(GetListingsParams(sort: 'popular', limit: 10));
  
  return result.fold(
    (failure) => throw Exception(failure.message),
    (listings) => listings,
  );
});
