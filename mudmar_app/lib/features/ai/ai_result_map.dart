import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../l10n/localization.dart';
import '../discovery/domain/venue.dart';

class AiResultMap extends StatelessWidget {
  const AiResultMap({super.key, required this.venues});
  final List<Venue> venues;

  @override
  Widget build(BuildContext context) {
    final pins = {
      for (final venue in venues)
        if (venue.point != null)
          Marker(
            markerId: MarkerId(venue.id),
            position: LatLng(venue.point!.latitude, venue.point!.longitude),
            infoWindow: InfoWindow(
              title: venue.name,
              snippet: venue.priceLabel(context.l10n),
              onTap: () => context.push('/places/${venue.id}'),
            ),
          ),
    };
    final lat = pins.map((m) => m.position.latitude);
    final lng = pins.map((m) => m.position.longitude);
    final bounds = LatLngBounds(
      southwest: LatLng(lat.reduce(math.min), lng.reduce(math.min)),
      northeast: LatLng(lat.reduce(math.max), lng.reduce(math.max)),
    );
    return ExpansionTile(
      leading: const Icon(Icons.map_outlined),
      title: Text(
        context.l10n.localeName.startsWith('ar')
            ? 'خريطة الأماكن المعروضة'
            : 'Map of displayed venues',
      ),
      children: [
        SizedBox(
          height: 220,
          child: GoogleMap(
            key: ValueKey(pins.length),
            initialCameraPosition: CameraPosition(
              target: pins.first.position,
              zoom: 14,
            ),
            markers: pins,
            myLocationButtonEnabled: false,
            mapToolbarEnabled: false,
            onMapCreated: (controller) async {
              if (bounds.southwest != bounds.northeast) {
                await controller.moveCamera(
                  CameraUpdate.newLatLngBounds(bounds, 40),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}
