import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../listings/presentation/widgets/listing_card.dart';
import '../controllers/favorites_controller.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesState = ref.watch(favoritesControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          tr('profile.myFavorites'),
          style: AppTypography.text2xl.copyWith(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: favoritesState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (error, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: AppColors.danger, size: 48),
              const SizedBox(height: 16),
              Text(
                error.toString(),
                style: AppTypography.textBase.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(favoritesControllerProvider.notifier).fetchFavorites(),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.brand),
                child: Text(tr('common.retry'), style: const TextStyle(color: Colors.black)),
              ),
            ],
          ),
        ),
        data: (favorites) {
          if (favorites.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, color: AppColors.textMuted.withOpacity(0.5), size: 64),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Text(
                      tr('profile.favoritesEmptySub'), // Need to add to en.json/ar.json
                      textAlign: TextAlign.center,
                      style: AppTypography.textLg.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.brand,
            onRefresh: () => ref.read(favoritesControllerProvider.notifier).fetchFavorites(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: favorites.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final favorite = favorites[index];
                return ListingCard(
                  listing: favorite.listing,
                  onTap: () {
                    context.pushNamed('listing_detail', pathParameters: {'slug': favorite.listing.slug?? ''});
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
