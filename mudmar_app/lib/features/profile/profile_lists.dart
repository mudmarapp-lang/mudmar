import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_controller.dart';
import '../favorites/favorite_controller.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/pagination_controller.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/paged_venue_list.dart';
import 'profile_controller.dart';
import 'profile_screens.dart';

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

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});
  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  final scroll = ScrollController();
  final rows = <Map<String, dynamic>>[];
  int? next = 1;
  bool busy = false;
  String? error;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 300) load();
    });
    Future.microtask(load);
  }

  Future<void> load() async {
    if (busy || next == null) return;
    final page = next!, run = generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await ref
          .read(profileApiProvider)
          .request('bookings?page=$page&per_page=10');
      if (!mounted || generation != run) return;
      setState(() {
        rows.addAll((data['data'] as List).cast<Map<String, dynamic>>());
        next = page < (data['last_page'] as int) ? page + 1 : null;
        busy = false;
      });
    } catch (e) {
      if (mounted && generation == run) {
        setState(() {
          busy = false;
          error = '$e';
        });
      }
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider.select((auth) => auth.value?.token), (_, _) {
      generation++;
      if (mounted) context.go('/profile');
    });
    if (ref.watch(authProvider).value == null) return const ProfileScreen();
    return DiscoveryShell(
      navigation: false,
      child: Column(
        children: [
          const PageHeading('حجوزاتي', subtitle: 'كل حجوزاتك في مكان واحد'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                generation++;
                setState(() {
                  rows.clear();
                  next = 1;
                  busy = false;
                });
                await load();
              },
              child: ListView(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  for (final booking in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        child: ListTile(
                          title: Text(
                            (booking['place'] as Map?)?['name'] as String? ??
                                'حجز #${booking['id']}',
                          ),
                          subtitle: Text(
                            '${_status(booking['status'] as String?)} · ${booking['total_riyal']} ر.س',
                          ),
                          onTap: booking['place_id'] == null
                              ? null
                              : () => context.push(
                                  '/places/${booking['place_id']}',
                                ),
                        ),
                      ),
                    ),
                  if (busy)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (error != null)
                    TextButton(
                      onPressed: load,
                      child: Text('$error · إعادة المحاولة'),
                    ),
                  if (!busy && error == null && rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('لا توجد حجوزات بعد')),
                    ),
                  if (!busy && error == null && next != null && rows.isNotEmpty)
                    TextButton(
                      onPressed: load,
                      child: const Text('تحميل المزيد'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _status(String? value) => switch (value) {
    'confirmed' => 'مؤكد',
    'cancelled' => 'ملغي',
    'pending' || 'pending_payment' => 'بانتظار التأكيد',
    'completed' => 'مكتمل',
    'expired' => 'منتهي',
    _ => value ?? '',
  };
}
