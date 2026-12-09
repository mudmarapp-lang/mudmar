import 'dart:async';
import '../../l10n/localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/discovery_controller.dart';
import '../discovery/domain/place_details.dart';

final comparisonProvider =
    NotifierProvider.autoDispose<ComparisonController, List<Venue>>(
      ComparisonController.new,
    );

class ComparisonController extends Notifier<List<Venue>> {
  @override
  List<Venue> build() => const [];

  void replace(List<Venue> venues) => state = List.unmodifiable(venues.take(2));

  void select(Venue venue, {int? slot}) {
    if (state.any((item) => item.id == venue.id)) return;
    final items = [...state];
    if (slot != null && slot >= 0 && slot < items.length) {
      items[slot] = venue;
    } else if (items.length < 2) {
      items.add(venue);
    }
    state = List.unmodifiable(items);
  }
}

final comparisonDetailsProvider = FutureProvider.autoDispose
    .family<({Venue place, int branches}), String>((ref, id) async {
      final repository = ref.watch(venueRepositoryProvider);
      final details = repository as PlaceDetailsRepository;
      final (place, branches) = await (
        repository.openPlace(id),
        details.branches(id),
      ).wait;
      // Keep successful details independently of the screen's selected pair.
      final cache = ref.keepAlive();
      final expiry = Timer(const Duration(minutes: 15), cache.close);
      ref.onDispose(expiry.cancel);
      return (place: place, branches: branches.total);
    }, retry: (_, _) => null);

String comparisonSummary(Venue a, Venue b, AppLocalizations l10n) {
  if (a.price != null &&
      b.price != null &&
      a.priceUnit.isNotEmpty &&
      a.pricePeriod != 'package' &&
      a.pricePeriod == b.pricePeriod &&
      a.price != b.price) {
    final cheaper = a.price! < b.price! ? a : b;
    return l10n.savesYouSar(
      (cheaper.name).toString(),
      (formatNumber((a.price! - b.price!).abs(), l10n.localeName)).toString(),
      (a.pricePeriod == '30'
              ? l10n.monthlySuffix
              : ' / ${a.priceUnitLabel(l10n)}')
          .toString(),
    );
  }
  return l10n.compareTheDetailsAndChooseWhatMatters;
}
