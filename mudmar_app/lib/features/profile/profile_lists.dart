import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_controller.dart';
import '../favorites/favorite_controller.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/pagination_controller.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/paged_venue_list.dart';
import 'profile_screens.dart';
export '../memberships/membership_screens.dart' show BookingsScreen;

final favoritesFeedProvider =
    AsyncNotifierProvider.autoDispose<FavoritesFeedController, VenueFeed>(
      FavoritesFeedController.new,
      retry: (_, _) => null,
    );

class FavoritesFeedController extends VenueFeedController {
  @override
  Future<VenueFeed> build() {
    ref.watch(authProvider.select((auth) => auth.value?.token));
    ref.watch(favoriteRevisionProvider);
    return firstPage(
      const VenueQuery(favoritesOnly: true, sort: VenueSort.rating),
    );
  }
}

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).value == null) return const ProfileScreen();
    return DiscoveryShell(
      navigation: false,
      child: Column(
        children: [
          const PageHeading('المفضلة', subtitle: 'أماكنك المحفوظة'),
          Expanded(
            child: ref
                .watch(favoritesFeedProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(favoritesFeedProvider),
                      child: const Text('تعذر تحميل المفضلة · إعادة المحاولة'),
                    ),
                  ),
                  data: (feed) => feed.items.isEmpty
                      ? const Center(child: Text('لا توجد أماكن محفوظة بعد'))
                      : RefreshIndicator(
                          onRefresh: () async {
                            ref.invalidate(favoritesFeedProvider);
                            await ref.read(favoritesFeedProvider.future);
                          },
                          child: PagedVenueList(
                            feed: feed,
                            onLoadMore: ref
                                .read(favoritesFeedProvider.notifier)
                                .loadMore,
                          ),
                        ),
                ),
          ),
        ],
      ),
    );
  }
}
