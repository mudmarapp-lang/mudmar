import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../listings/domain/entities/listing_entity.dart';

const int compareMinItems = 2;
const int compareMaxItems = 2;

class CompareState {
  final List<ListingEntity> items;

  CompareState({this.items = const []});

  CompareState copyWith({List<ListingEntity>? items}) {
    return CompareState(
      items: items ?? this.items,
    );
  }
}

class CompareController extends StateNotifier<CompareState> {
  CompareController() : super(CompareState());

  bool get isReady => state.items.length >= compareMinItems;
  bool get hasSlots => state.items.length < compareMaxItems;

  void addListing(ListingEntity listing) {
    if (state.items.length >= compareMaxItems) return;
    if (state.items.any((item) => item.id == listing.id)) return;
    
    state = state.copyWith(items: [...state.items, listing]);
  }

  void removeListing(String id) {
    state = state.copyWith(
      items: state.items.where((item) => item.id != id).toList(),
    );
  }

  void toggleListing(ListingEntity listing) {
    if (isSelected(listing.id)) {
      removeListing(listing.id);
    } else {
      addListing(listing);
    }
  }

  bool isSelected(String id) {
    return state.items.any((item) => item.id == id);
  }

  void clear() {
    state = state.copyWith(items: []);
  }
}

// Use keepAlive so the comparison state isn't lost when navigating away
final compareControllerProvider =
    StateNotifierProvider<CompareController, CompareState>((ref) {
  return CompareController();
});
