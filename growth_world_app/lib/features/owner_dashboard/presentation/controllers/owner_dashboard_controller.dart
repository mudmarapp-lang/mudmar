import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/features/owner_dashboard/data/models/owner_dashboard_models.dart';
import 'package:Mudmar_app/features/owner_dashboard/data/repositories/owner_dashboard_repository.dart';

final ownerDashboardControllerProvider =
    AsyncNotifierProvider<OwnerDashboardController, OwnerDashboardState>(
      OwnerDashboardController.new,
    );

class OwnerDashboardState {
  final OwnerOverviewModel overview;
  final List<OwnerListingRowModel> listings;

  OwnerDashboardState({required this.overview, required this.listings});
}

class OwnerDashboardController extends AsyncNotifier<OwnerDashboardState> {
  late final OwnerDashboardRepository _repository;

  @override
  Future<OwnerDashboardState> build() async {
    _repository = ref.watch(ownerDashboardRepositoryProvider);
    return _fetchData();
  }

  Future<OwnerDashboardState> _fetchData() async {
    final overview = await _repository.getOverview();
    final listings = await _repository.getListings();

    return OwnerDashboardState(overview: overview, listings: listings);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchData());
  }
}
