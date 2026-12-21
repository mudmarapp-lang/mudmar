import '../../../core/design/shimmer.dart';
import 'widgets/amenity_icon.dart';
import '../../../l10n/localization.dart';
import '../../auth/auth_sheet.dart';
import 'package:flutter/material.dart';
import '../../memberships/checkout_screen.dart';
import '../../memberships/membership.dart' show membershipDuration;
import '../../memberships/slot_checkout_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../domain/venue.dart';
import '../domain/place_details.dart';
import 'discovery_controller.dart';
import 'place_screen.dart';
import 'widgets/discovery_shell.dart';
import 'widgets/place_widgets.dart';
import 'widgets/working_hours.dart';

/// Requests one bounded page at a time, including after a retry.
class DetailFeed<T> extends ChangeNotifier {
  DetailFeed(this.load);
  final Future<DetailPage<T>> Function(int page) load;
  final List<T> items = [];
  int? nextPage = 1;
  int total = 0;
  bool loading = false, failed = false, _disposed = false;
  Future<void> more() async {
    if (loading || nextPage == null || _disposed) return;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final page = await load(nextPage!);
      if (_disposed) return;
      items.addAll(page.items);
      total = page.total;
      nextPage = page.nextPage;
    } catch (_) {
      if (!_disposed) failed = true;
    } finally {
      if (!_disposed) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class DetailFeedList<T> extends StatelessWidget {
  const DetailFeedList({
    super.key,
    required this.feed,
    required this.itemBuilder,
    this.header,
    this.footer,
    this.empty,
    this.shrinkWrap = false,
  });
  final DetailFeed<T> feed;
  final Widget Function(T item) itemBuilder;
  final Widget? header, footer;
  final String? empty;
  final bool shrinkWrap;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: feed,
    builder: (context, _) => NotificationListener<ScrollNotification>(
      onNotification: (event) {
        if (event.metrics.extentAfter < 240 && !feed.failed) feed.more();
        return false;
      },
      child: ListView.builder(
        shrinkWrap: shrinkWrap,
        padding: EdgeInsets.fromLTRB(24, 0, 24, shrinkWrap ? 0 : 24),
        itemCount: feed.items.length + 3,
        itemBuilder: (context, index) {
          if (index == 0) return header ?? const SizedBox.shrink();
          if (index <= feed.items.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: itemBuilder(feed.items[index - 1]),
            );
          }
          if (index == feed.items.length + 1) {
            if (feed.loading) {
              return SkeletonRows(count: feed.items.isEmpty ? 3 : 1);
            }
            if (feed.failed) {
              return DetailFeedback(
                context.l10n.unableToLoadData,
                retry: feed.more,
              );
            }
            if (feed.items.isEmpty) {
              return DetailFeedback(empty ?? context.l10n.noDataAvailable);
            }
            if (feed.nextPage != null) {
              return TextButton(
                onPressed: feed.more,
                child: Text(context.l10n.showMore),
              );
            }
            return const SizedBox.shrink();
          }
          return footer ?? const SizedBox.shrink();
        },
      ),
    ),
  );
}

class PlacePackagesSheet extends ConsumerStatefulWidget {
  const PlacePackagesSheet({
    super.key,
    required this.place,
    this.initialPackageId,
  });
  final String? initialPackageId;
  final Venue place;
  @override
  ConsumerState<PlacePackagesSheet> createState() => _PlacePackagesSheetState();
}

class _PlacePackagesSheetState extends ConsumerState<PlacePackagesSheet> {
  late final DetailFeed<PlacePackage> _feed;
  PlacePackage? _selected;
  @override
  void initState() {
    super.initState();
    _feed = DetailFeed(
      (page) => ref
          .read(placeDetailsRepositoryProvider)
          .packages(widget.place.id, page: page),
    );
    _feed.addListener(_updated);
    _feed.more();
  }

  void _updated() {
    if (mounted) {
      setState(() {
        _selected ??=
            _feed.items
                .where((pack) => pack.id == widget.initialPackageId)
                .firstOrNull ??
            _feed.items.firstOrNull;
      });
    }
  }

  @override
  void dispose() {
    _feed.removeListener(_updated);
    _feed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Text(
              context.l10n.chooseYourPackage,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Flexible(
            child: DetailFeedList(
              shrinkWrap: true,
              feed: _feed,
              itemBuilder: (pack) => _PackageOption(
                package: pack,
                selected: _selected?.id == pack.id,
                onTap: () => setState(() => _selected = pack),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
            child: DetailAction(
              context.l10n.continueLabel,
              primary: true,
              onTap: _selected == null
                  ? null
                  : () => showBookingHandoff(
                      context,
                      widget.place,
                      package: _selected,
                    ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PackageOption extends StatelessWidget {
  const _PackageOption({
    required this.package,
    required this.selected,
    required this.onTap,
  });

  final PlacePackage package;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final benefits = package.description
        .split(RegExp(r' · |\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && line != package.name);
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: DetailCard(
        selected: selected,
        color: selected ? AppColors.soft : Colors.white,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 10,
              children: [
                PlaceIcon(selected ? 'Radio' : 'Radio1', size: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      DetailText(package.name, bold: true, size: 16),
                      DetailText(
                        l.membershipDuration2(
                          membershipDuration(package.days, l),
                        ),
                        size: 12,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
                DetailText(
                  package.priceLabel(l),
                  size: 19,
                  bold: true,
                  color: AppColors.brand,
                ),
              ],
            ),
            if (selected && benefits.isNotEmpty) ...[
              const Divider(height: 24, color: AppColors.line),
              Column(
                spacing: 6,
                children: [
                  for (final benefit in benefits)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        const PlaceIcon('IconCheck', size: 18),
                        Expanded(child: DetailText(benefit, size: 13)),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void showBookingHandoff(
  BuildContext context,
  Venue place, {
  PlacePackage? package,
  PlaceSlot? slot,
  PlaceResource? resource,
}) {
  requireAuth(
    context,
    () => _showAuthenticatedBookingHandoff(
      context,
      place,
      package: package,
      slot: slot,
      resource: resource,
    ),
  );
}

void _showAuthenticatedBookingHandoff(
  BuildContext context,
  Venue place, {
  PlacePackage? package,
  PlaceSlot? slot,
  PlaceResource? resource,
}) {
  if (package != null) {
    context.push('/checkout', extra: MembershipCheckout(place, package));
    return;
  }
  if (slot != null && resource != null && slot.available) {
    context.push('/slot-checkout', extra: SlotCheckout(place, resource, slot));
  }
}

class PlaceGalleryScreen extends ConsumerStatefulWidget {
  const PlaceGalleryScreen({super.key, required this.place});
  final Venue place;
  @override
  ConsumerState<PlaceGalleryScreen> createState() => _PlaceGalleryScreenState();
}

class _PlaceGalleryScreenState extends ConsumerState<PlaceGalleryScreen> {
  late final DetailFeed<PlacePhoto> _feed;
  final _controller = PageController();
  int _index = 0;
  @override
  void initState() {
    super.initState();
    _feed = DetailFeed(
      (page) => ref
          .read(placeDetailsRepositoryProvider)
          .photos(widget.place.id, page: page),
    );
    _feed.more();
  }

  @override
  void dispose() {
    _controller.dispose();
    _feed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DiscoveryShell(
    navigation: false,
    child: Column(
      children: [
        PageHeading(context.l10n.venuePhotos),
        Expanded(
          child: ListenableBuilder(
            listenable: _feed,
            builder: (context, _) {
              if (_feed.items.isEmpty) {
                return _feed.loading
                    ? const Shimmer(
                        child: Column(
                          spacing: 16,
                          children: [
                            Expanded(
                              flex: 4,
                              child: SizedBox.expand(child: SkeletonBlock(200)),
                            ),
                            Expanded(
                              child: Row(
                                spacing: 8,
                                children: [
                                  Expanded(child: SkeletonBlock(110)),
                                  Expanded(child: SkeletonBlock(110)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : DetailFeedback(
                        _feed.failed
                            ? context.l10n.unableToLoadPhotos
                            : context.l10n.thisVenueHasnTAddedPhotosYet,
                        retry: _feed.failed ? _feed.more : null,
                      );
              }
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  SizedBox(
                    height: 330,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _feed.items.length,
                        onPageChanged: (i) {
                          setState(() => _index = i);
                          if (i >= _feed.items.length - 2 && !_feed.failed) {
                            _feed.more();
                          }
                        },
                        itemBuilder: (_, i) => InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          child: SizedBox.expand(
                            child: PlaceImage(_feed.items[i].url),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DetailText(
                    context.l10n.photoPosition(
                      (formatNumber(
                        _index + 1,
                        context.l10n.localeName,
                      )).toString(),
                      (formatNumber(
                        _feed.total,
                        context.l10n.localeName,
                      )).toString(),
                      (_feed.items[_index].caption.isEmpty
                              ? ''
                              : ' · ${_feed.items[_index].caption}')
                          .toString(),
                    ),
                    bold: true,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 110,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _feed.items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => Semantics(
                        label: context.l10n.photo((i + 1).toString()),
                        button: true,
                        selected: i == _index,
                        child: GestureDetector(
                          onTap: () => _controller.animateToPage(
                            i,
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOut,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: SizedBox(
                              width: 163,
                              child: PlaceImage(_feed.items[i].url),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DetailText(
                    context.l10n.swipeToBrowsePhotos,
                    size: 12,
                    color: AppColors.muted,
                  ),
                  if (_feed.failed)
                    DetailFeedback(
                      context.l10n.unableToLoadMorePhotos,
                      retry: _feed.more,
                    ),
                  if (_feed.loading)
                    const Shimmer(child: SkeletonBlock(12, width: 140)),
                  if (_index == _feed.items.length - 1 &&
                      _feed.nextPage != null &&
                      !_feed.loading)
                    TextButton(
                      onPressed: _feed.more,
                      child: Text(context.l10n.showMorePhotos),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

class PlaceBranchesScreen extends ConsumerStatefulWidget {
  const PlaceBranchesScreen({super.key, required this.place});
  final Venue place;
  @override
  ConsumerState<PlaceBranchesScreen> createState() =>
      _PlaceBranchesScreenState();
}

class _PlaceBranchesScreenState extends ConsumerState<PlaceBranchesScreen> {
  late final DetailFeed<Venue> _feed;
  @override
  void initState() {
    super.initState();
    final origin = ref.read(locationPointProvider);
    _feed = DetailFeed(
      (page) => ref
          .read(placeDetailsRepositoryProvider)
          .branches(
            widget.place.id,
            page: page,
            latitude: origin?.latitude,
            longitude: origin?.longitude,
          ),
    );
    _feed.more();
  }

  @override
  void dispose() {
    _feed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DiscoveryShell(
    child: Column(
      children: [
        ListenableBuilder(
          listenable: _feed,
          builder: (_, _) => PageHeading(
            context.l10n.venueBranches,
            subtitle: context.l10n.branches(
              (formatNumber(_feed.total, context.l10n.localeName)).toString(),
              (ref.read(locationPointProvider) == null
                      ? ''
                      : context.l10n.sortedByDistanceSuffix)
                  .toString(),
            ),
          ),
        ),
        Expanded(
          child: DetailFeedList(
            feed: _feed,
            header: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DetailAction(
                context.l10n.viewBranchesOnTheMap,
                soft: true,
                icon: 'IconMapPin',
                onTap: () => _branchMap(context, widget.place.id),
              ),
            ),
            itemBuilder: (branch) => DetailCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => context.push('/places/${branch.id}'),
                          child: DetailText(
                            branch.district.isEmpty
                                ? branch.name
                                : branch.district,
                            bold: true,
                            size: 18,
                          ),
                        ),
                      ),
                      if (branch.distance != null)
                        DetailText(
                          formatDistance(branch.distance!, context.l10n),
                          size: 12,
                          bold: true,
                          color: AppColors.brand,
                        ),
                    ],
                  ),
                  DetailText(branch.address, size: 12, color: AppColors.muted),
                  TodayWorkingHours(place: branch),
                  DetailAction(
                    context.l10n.directions,
                    icon: 'IconNavigation',
                    soft: true,
                    onTap: () => openPlaceLink(context, directionsLink(branch)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
  void _branchMap(BuildContext context, String id) => openPlaceLink(
    context,
    Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': widget.place.name.split('—').first.trim(),
    }),
  );
}

class PlaceFacilitiesScreen extends StatelessWidget {
  const PlaceFacilitiesScreen({super.key, required this.place});
  final Venue place;
  static const _groups = <String, List<String>>{
    'training': [
      'مدرب',
      'تغذ',
      'حصص',
      'تدريب',
      'لياقة',
      'مقاومة',
      'trainer',
      'nutrition',
      'class',
      'training',
      'fitness',
      'resistance',
    ],
    'relaxation': [
      'مسبح',
      'ساونا',
      'بخار',
      'جاكوزي',
      'pool',
      'sauna',
      'steam',
      'jacuzzi',
    ],
    'comfort': [
      'خزائن',
      'دش',
      'مناشف',
      'تكييف',
      'locker',
      'shower',
      'towel',
      'air conditioning',
    ],
    'services': [
      'واي',
      'مواقف',
      'مقهى',
      'مصعد',
      'ساعة',
      'wi-fi',
      'parking',
      'café',
      'cafe',
      'lift',
      'hour',
    ],
    'everyone': ['رجال', 'نساء', 'عائلي', 'men', 'women', 'family'],
    'accessibility': [
      'إعاقة',
      'صلاة',
      'وصول',
      'disability',
      'prayer',
      'access',
    ],
  };
  @override
  Widget build(BuildContext context) {
    final labels = {
      'training': context.l10n.trainingAndWellness,
      'relaxation': context.l10n.relaxation,
      'comfort': context.l10n.comfortAtTheVenue,
      'services': context.l10n.services,
      'everyone': context.l10n.spacesForEveryone,
      'accessibility': context.l10n.accessibility,
      'other': context.l10n.otherFacilities,
    };
    final groups = <String, List<String>>{};
    for (final amenity in place.amenities) {
      final group =
          _groups.entries
              .where((e) => e.value.any(amenity.toLowerCase().contains))
              .firstOrNull
              ?.key ??
          'other';
      groups.putIfAbsent(group, () => []).add(amenity);
    }
    return DiscoveryShell(
      navigation: false,
      child: Column(
        children: [
          PageHeading(context.l10n.facilitiesForYourWorkout),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
                DetailText(place.name, size: 16, bold: true),
                const SizedBox(height: 16),
                for (final group
                    in [..._groups.keys, 'other']
                        .where(groups.containsKey)
                        .map((key) => MapEntry(key, groups[key]!)))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DetailCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          DetailText(labels[group.key]!, size: 15, bold: true),
                          for (final amenity in group.value)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                spacing: 10,
                                children: [
                                  AmenityIcon(
                                    place.amenityDetails
                                        .where((a) => a.name == amenity)
                                        .firstOrNull
                                        ?.icon,
                                  ),
                                  Expanded(
                                    child: DetailText(amenity, size: 12),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (groups.isEmpty)
                  DetailFeedback(context.l10n.thisVenueHasnTAddedFacilitiesYet),
                DetailText(
                  context.l10n.onlyFacilitiesAvailableAtThisVenueAre,
                  size: 12,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
