import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';

final adminOverviewProvider = FutureProvider.autoDispose<AdminOverviewModel>((ref) {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getOverview();
});

class AdminUsersNotifier extends AutoDisposeAsyncNotifier<Map<String, dynamic>> {
  int _page = 1;
  final int _limit = 20;
  String? _searchQuery;

  @override
  Future<Map<String, dynamic>> build() async {
    return _fetchUsers();
  }

  Future<Map<String, dynamic>> _fetchUsers() async {
    final repo = ref.read(adminRepositoryProvider);
    return repo.getUsers(_page, _limit, search: _searchQuery);
  }

  void search(String query) {
    _searchQuery = query;
    _page = 1;
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    // Basic pagination logic (can be improved with specialized paged states)
    if (state.isLoading || !state.hasValue) return;
    
    final currentData = state.value!;
    final totalPages = currentData['totalPages'] ?? 1;
    if (_page >= totalPages) return;

    _page++;
    state = const AsyncValue.loading();
    try {
      final newData = await _fetchUsers();
      final currentUsers = currentData['users'] as List;
      final newUsers = newData['users'] as List;
      
      state = AsyncValue.data({
        ...newData,
        'users': [...currentUsers, ...newUsers],
      });
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final adminUsersProvider = AutoDisposeAsyncNotifierProvider<AdminUsersNotifier, Map<String, dynamic>>(
  AdminUsersNotifier.new,
);

class AdminListingsNotifier extends AutoDisposeAsyncNotifier<Map<String, dynamic>> {
  int _page = 1;
  final int _limit = 20;
  String? _status;
  String? _searchQuery;

  @override
  Future<Map<String, dynamic>> build() async {
    return _fetchListings();
  }

  Future<Map<String, dynamic>> _fetchListings() async {
    final repo = ref.read(adminRepositoryProvider);
    return repo.getListings(_page, _limit, status: _status, search: _searchQuery);
  }

  void setFilter(String? status) {
    _status = status;
    _page = 1;
    ref.invalidateSelf();
  }

  void search(String query) {
    _searchQuery = query;
    _page = 1;
    ref.invalidateSelf();
  }
}

final adminListingsProvider = AutoDisposeAsyncNotifierProvider<AdminListingsNotifier, Map<String, dynamic>>(
  AdminListingsNotifier.new,
);

class AdminReviewsNotifier extends AutoDisposeAsyncNotifier<Map<String, dynamic>> {
  int _page = 1;
  final int _limit = 20;
  String? _status = 'pending';
  bool? _flagged;

  @override
  Future<Map<String, dynamic>> build() async {
    return _fetchReviews();
  }

  Future<Map<String, dynamic>> _fetchReviews() async {
    final repo = ref.read(adminRepositoryProvider);
    return repo.getReviews(_page, _limit, status: _status, flagged: _flagged);
  }

  void setFilter({String? status, bool? flagged}) {
    _status = status;
    _flagged = flagged;
    _page = 1;
    ref.invalidateSelf();
  }
}

final adminReviewsProvider = AutoDisposeAsyncNotifierProvider<AdminReviewsNotifier, Map<String, dynamic>>(
  AdminReviewsNotifier.new,
);

final adminCategoriesProvider = FutureProvider.autoDispose<List<AdminCategoryRow>>((ref) {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getCategories();
});

final adminSettingsProvider = FutureProvider.autoDispose<AdminSettingsModel>((ref) {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getSettings();
});

class AdminAuditNotifier extends AutoDisposeAsyncNotifier<Map<String, dynamic>> {
  int _page = 1;
  final int _limit = 20;
  String? _action;

  @override
  Future<Map<String, dynamic>> build() async {
    return _fetchAudit();
  }

  Future<Map<String, dynamic>> _fetchAudit() async {
    final repo = ref.read(adminRepositoryProvider);
    return repo.getAuditLog(_page, _limit, action: _action);
  }

  void setFilter(String? action) {
    _action = action;
    _page = 1;
    ref.invalidateSelf();
  }
}

final adminAuditProvider = AutoDisposeAsyncNotifierProvider<AdminAuditNotifier, Map<String, dynamic>>(
  AdminAuditNotifier.new,
);
