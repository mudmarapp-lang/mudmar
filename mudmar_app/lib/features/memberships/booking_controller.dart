import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_controller.dart';
import '../profile/profile_controller.dart';
import '../../core/network/authenticated_api.dart';
import 'booking_api.dart';
import 'booking_repository.dart';
import 'membership.dart';

final bookingApiProvider = Provider<BookingApi>(
  (ref) => BookingApi(ref.watch(authenticatedApiProvider)),
);
final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => BookingRepository(
    ref.watch(bookingApiProvider),
    onCreated: () {
      if (ref.mounted) ref.invalidate(profileProvider);
    },
  ),
);

final membershipProvider = FutureProvider.autoDispose
    .family<Membership, String>((ref, id) async {
      ref.watch(authProvider.select((value) => value.value?.token));
      final booking = await ref.read(bookingRepositoryProvider).details(id);
      if (!ref.mounted) return booking;
      final expiry = booking.pending
          ? booking.pendingDeadline
          : (booking.start?.isAfter(DateTime.now()) == true
                ? booking.start
                : booking.end);
      if (expiry != null && expiry.isAfter(DateTime.now())) {
        final timer = Timer(
          expiry.difference(DateTime.now()),
          ref.invalidateSelf,
        );
        ref.onDispose(timer.cancel);
      }
      final refresh = Timer(const Duration(seconds: 30), ref.invalidateSelf);
      ref.onDispose(refresh.cancel);
      return booking;
    }, retry: (_, _) => null);

final accessProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
      ref.watch(authProvider.select((value) => value.value?.token));
      return ref.read(bookingRepositoryProvider).access(id);
    }, retry: (_, _) => null);

class BookingsState {
  const BookingsState({
    this.items = const [],
    this.nextPage = 1,
    this.filter = 'all',
    this.busy = false,
    this.error,
  });
  final List<Membership> items;
  final int? nextPage;
  final String filter;
  final bool busy;
  final String? error;
}

// A route keeps its own filters, pages, and in-flight requests.
final bookingsProvider = NotifierProvider.autoDispose
    .family<BookingsController, BookingsState, Object>(
      (_) => BookingsController(),
    );

class BookingsController extends Notifier<BookingsState> {
  int _generation = 0;

  @override
  BookingsState build() {
    ref.listen(authProvider.select((value) => value.value?.token), (
      previous,
      current,
    ) {
      if (previous != null && previous != current) {
        _generation++;
        state = const BookingsState();
      }
    });
    return const BookingsState();
  }

  Future<void> load() async {
    final current = state;
    if (current.busy || current.nextPage == null) return;
    final generation = _generation;
    final page = current.nextPage!;
    state = BookingsState(
      items: current.items,
      nextPage: page,
      filter: current.filter,
      busy: true,
    );
    try {
      final result = await ref
          .read(bookingRepositoryProvider)
          .page(page: page, status: current.filter);
      if (!ref.mounted || generation != _generation) return;
      state = BookingsState(
        items: List.unmodifiable([...current.items, ...result.items]),
        nextPage: result.nextPage,
        filter: current.filter,
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = BookingsState(
        items: current.items,
        nextPage: page,
        filter: current.filter,
        error: '$error',
      );
    }
  }

  Future<void> refresh([String? status]) async {
    _generation++;
    state = BookingsState(filter: status ?? state.filter);
    await load();
  }
}
