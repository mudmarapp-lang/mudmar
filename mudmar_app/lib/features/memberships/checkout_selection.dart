import '../discovery/domain/venue.dart';
import '../discovery/domain/place_details.dart';

class MembershipCheckout {
  const MembershipCheckout(this.place, this.package);
  final Venue place;
  final PlacePackage package;
}

class SlotCheckout {
  const SlotCheckout(this.place, this.resource, this.slot);
  final Venue place;
  final PlaceResource resource;
  final PlaceSlot slot;
}
