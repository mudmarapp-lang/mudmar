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
    this.total,
    this.featured,
    this.filter = 'all',
    this.busy = false,
    this.error,
  });
  final List<Membership> items;
  final Membership? featured;
  bool get initialLoading => items.isEmpty && nextPage == 1 && error == null;
  final int? nextPage, total;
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
  Timer? _startTimer;

  @override
  BookingsState build() {
    ref.onDispose(() => _startTimer?.cancel());
    ref.listen(authProvider.select((value) => value.value?.token), (
      previous,
      current,
    ) {
      if (previous != null && previous != current) {
        _startTimer?.cancel();
        _generation++;
        state = const BookingsState();
      }
    });
    return const BookingsState();
  }

  // The regular list is newest-first. Only the upcoming query orders by start time.
  Future<Membership?> _upcoming(BookingRepository repository) async {
    try {
      final page = await repository
          .page(page: 1, status: 'upcoming')
          .timeout(const Duration(seconds: 4));
      final next = page.items.firstOrNull;
      if (next == null || !next.isSlot || next.bookingState != 'confirmed') {
        return null;
      }
      return next;
    } catch (_) {
      // An unavailable highlight must not block access to the booking list.
      return null;
    }
  }

  Future<void> load() async {
    final current = state;
    if (current.busy || current.nextPage == null) return;
    final generation = _generation;
    final page = current.nextPage!;
    state = BookingsState(
      items: current.items,
      featured: current.featured,
      nextPage: page,
      total: current.total,
      filter: current.filter,
      busy: true,
    );
    try {
      final repository = ref.read(bookingRepositoryProvider);
      final highlight =
          page == 1 && (current.filter == 'all' || current.filter == 'active')
          ? _upcoming(repository)
          : null;
      final result = await repository.page(page: page, status: current.filter);
      if (!ref.mounted || generation != _generation) return;
      var featured = current.featured;
      if (page == 1) {
        featured = result.items.isEmpty ? null : await highlight;
        if (!ref.mounted || generation != _generation) return;
        _startTimer?.cancel();
        final delay = featured?.start?.difference(DateTime.now());
        if (delay == null || delay <= Duration.zero) {
          featured = null;
        } else {
          _startTimer = Timer(delay, () => refresh());
        }
      }
      state = BookingsState(
        items: List.unmodifiable([
          if (page > 1) ...current.items,
          ...result.items,
        ]),
        featured: featured,
        nextPage: result.nextPage,
        total: result.total,
        filter: current.filter,
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = BookingsState(
        items: current.items,
        featured: current.featured,
        nextPage: page,
        total: current.total,
        filter: current.filter,
        error: '$error',
      );
    }
  }

  Future<void> refresh([String? status]) async {
    _generation++;
    final filter = status ?? state.filter;
    if (filter != state.filter) {
      _startTimer?.cancel();
      state = BookingsState(filter: filter);
    } else {
      state = BookingsState(
        filter: filter,
        items: state.items,
        total: state.total,
        featured: state.featured,
      );
    }
    await load();
  }
}
