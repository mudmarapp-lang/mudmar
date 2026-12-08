import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/venue.dart';
import 'discovery_controller.dart';
import 'pagination_controller.dart';
import 'search_screen.dart';
import 'widgets/discovery_shell.dart';

class PlaceScreen extends ConsumerStatefulWidget {
  const PlaceScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends ConsumerState<PlaceScreen> {
  late Future<Venue> _place;
  @override
  void initState() {
    super.initState();
    _place = _open();
  }

  Future<Venue> _open() async {
    final place = await ref.read(venueRepositoryProvider).openPlace(widget.id);
    if (mounted) {
      ref.invalidate(mostVisitedVenuesProvider);
      ref.invalidate(mostVisitedFeedProvider);
    }
    return place;
  }

  @override
  Widget build(BuildContext context) => DiscoveryShell(
    child: Column(
      children: [
        const PageHeading('تفاصيل المكان'),
        Expanded(
          child: FutureBuilder<Venue>(
            future: _place,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return SearchMessage(
                  error: true,
                  onPrimary: () => setState(() => _place = _open()),
                  onSecondary: () =>
                      context.canPop() ? context.pop() : context.go('/'),
                );
              }
              final place = snapshot.data;
              if (place == null) return const SearchLoading();
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (place.image.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: place.image.startsWith('assets/')
                          ? Image.asset(
                              place.image,
                              height: 220,
                              fit: BoxFit.cover,
                            )
                          : Image.network(
                              place.image,
                              height: 220,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(
                                height: 120,
                                child: Icon(Icons.image_not_supported_outlined),
                              ),
                            ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    place.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(place.location),
                  const SizedBox(height: 8),
                  Text(
                    place.rating == null
                        ? place.ratingLabel
                        : '${place.ratingLabel} من 5 · ${arabicNumber(place.reviewCount)} تقييم',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    place.priceLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (place.description.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(place.description),
                  ],
                  if (place.amenities.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(place.amenities.join(' · ')),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
