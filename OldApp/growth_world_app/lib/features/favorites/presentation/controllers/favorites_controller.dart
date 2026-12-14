import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/core/di/providers.dart';
import 'package:Mudmar_app/core/usecases/usecase.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/datasources/favorites_remote_datasource.dart';
import '../../data/repositories/favorites_repository_impl.dart';
import '../../domain/entities/favorite_entity.dart';
import '../../domain/repositories/i_favorites_repository.dart';
import '../../domain/usecases/get_favorites_usecase.dart';
import '../../domain/usecases/get_favorite_status_usecase.dart';
import '../../domain/usecases/toggle_favorite_usecase.dart';

// --- Providers ---

final favoritesRemoteDataSourceProvider = Provider<FavoritesRemoteDataSource>((
  ref,
) {
  final dioClient = ref.read(dioClientProvider);
  return FavoritesRemoteDataSource(dioClient);
});

final favoritesRepositoryProvider = Provider<IFavoritesRepository>((ref) {
  final remoteSource = ref.read(favoritesRemoteDataSourceProvider);
  return FavoritesRepositoryImpl(remoteSource);
});

final getFavoritesUseCaseProvider = Provider<GetFavoritesUseCase>((ref) {
  final repository = ref.read(favoritesRepositoryProvider);
  return GetFavoritesUseCase(repository);
});

final toggleFavoriteUseCaseProvider = Provider<ToggleFavoriteUseCase>((ref) {
  final repository = ref.read(favoritesRepositoryProvider);
  return ToggleFavoriteUseCase(repository);
});

final getFavoriteStatusUseCaseProvider = Provider<GetFavoriteStatusUseCase>((
  ref,
) {
  final repository = ref.read(favoritesRepositoryProvider);
  return GetFavoriteStatusUseCase(repository);
});

// --- Controller ---

class FavoritesController
    extends StateNotifier<AsyncValue<List<FavoriteEntity>>> {
  final GetFavoritesUseCase _getFavoritesUseCase;
  final ToggleFavoriteUseCase _toggleFavoriteUseCase;

  FavoritesController(this._getFavoritesUseCase, this._toggleFavoriteUseCase)
    : super(const AsyncValue.loading()) {
    fetchFavorites();
  }

  Future<void> fetchFavorites() async {
    state = const AsyncValue.loading();
    final result = await _getFavoritesUseCase(const NoParams());
    result.fold(
      (failure) =>
          state = AsyncValue.error(failure.message, StackTrace.current),
      (favorites) => state = AsyncValue.data(favorites),
    );
  }

  Future<String?> toggleFavorite(String listingId) async {
    final result = await _toggleFavoriteUseCase(listingId);
    return result.fold(
      (failure) {
        return failure.message; // Return the error message
      },
      (_) {
        // Refresh favorites list after toggle
        fetchFavorites();
        return null; // Null means success
      },
    );
  }
}

final favoritesControllerProvider =
    StateNotifierProvider<
      FavoritesController,
      AsyncValue<List<FavoriteEntity>>
    >((ref) {
      final getFavorites = ref.read(getFavoritesUseCaseProvider);
      final toggleFavorite = ref.read(toggleFavoriteUseCaseProvider);
      return FavoritesController(getFavorites, toggleFavorite);
    });

final listingFavoriteStatusProvider = FutureProvider.family<bool, String>((
  ref,
  listingId,
) async {
  final getFavoriteStatus = ref.read(getFavoriteStatusUseCaseProvider);
  final result = await getFavoriteStatus(listingId);
  return result.fold((failure) => false, (isFavorite) => isFavorite);
});
