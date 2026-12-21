import '../../../core/design/shimmer.dart';
import 'widgets/amenity_icon.dart';
import '../../../l10n/localization.dart';
import '../../favorites/favorite_controller.dart';
import '../../compare/compare_controller.dart';
import '../../auth/auth_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/design/app_theme.dart';
import '../domain/venue.dart';
import '../domain/place_details.dart';
import 'discovery_controller.dart';
import 'pagination_controller.dart';
import 'search_screen.dart';
import 'widgets/discovery_shell.dart';
import 'widgets/place_widgets.dart';
import 'widgets/working_hours.dart';
import 'place_support_screens.dart';
import 'place_time_booking.dart';
import '../../memberships/membership.dart' show membershipTime;

final placeDetailsRepositoryProvider = Provider<PlaceDetailsRepository>(
  (ref) => ref.watch(venueRepositoryProvider) as PlaceDetailsRepository,
);

Future<void> openPlaceLink(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    /* Show a recoverable message below. */
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.unableToOpenTheLinkPleaseTry)),
    );
  }
}

Uri directionsLink(Venue place) => Uri.https('www.google.com', '/maps/dir/', {
  'api': '1',
  'destination': place.point == null
      ? '${place.address} ${place.city}'
      : '${place.point!.latitude},${place.point!.longitude}',
});

class PlacePackagesPage extends Page<void> {
  const PlacePackagesPage({super.key, required this.id, this.initialPlace});
  final String id;
  final Venue? initialPlace;

  @override
  Route<void> createRoute(BuildContext context) => ModalBottomSheetRoute<void>(
    settings: this,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    builder: (_) =>
        PlaceScreen(id: id, section: 'packages', initialPlace: initialPlace),
  );
}

class PlaceScreen extends ConsumerStatefulWidget {
  const PlaceScreen({
    super.key,
    required this.id,
    this.section,
    this.initialPlace,
  });
  final String id;
  final String? section;
  final Venue? initialPlace;
  @override
  ConsumerState<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends ConsumerState<PlaceScreen> {
  late Future<Venue> _place;
  @override
  void initState() {
    super.initState();
    _place = widget.initialPlace == null
        ? _open()
        : Future.value(widget.initialPlace);
  }

  @override
  void didUpdateWidget(covariant PlaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _place = widget.initialPlace == null
          ? _open()
          : Future.value(widget.initialPlace);
    }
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
  Widget build(BuildContext context) => FutureBuilder<Venue>(
    future: _place,
    builder: (context, snapshot) {
      if (widget.section == 'packages') {
        final place = snapshot.data;
        if (snapshot.hasError) {
          return DetailFeedback(
            context.l10n.unableToLoadData,
            retry: () => setState(() => _place = _open()),
          );
        }
        if (place == null) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: SingleChildScrollView(child: SkeletonRows()),
          );
        }
        return PlacePackagesSheet(
          place: place,
          initialPackageId: GoRouterState.of(
            context,
          ).uri.queryParameters['packageId'],
        );
      }
      if (snapshot.hasError) {
        return DiscoveryShell(
          navigation: false,
          child: Column(
            children: [
              PageHeading(context.l10n.venueDetails),
              Expanded(
                child: SearchMessage(
                  error: true,
                  onPrimary: () => setState(() => _place = _open()),
                  onSecondary: () =>
                      context.canPop() ? context.pop() : context.go('/'),
                ),
              ),
            ],
          ),
        );
      }
      final place = snapshot.data;
      if (place == null) {
        return const DiscoveryShell(navigation: false, child: SearchLoading());
      }
      return switch (widget.section) {
        'gallery' => PlaceGalleryScreen(place: place),
        'branches' => PlaceBranchesScreen(place: place),
        'facilities' => PlaceFacilitiesScreen(place: place),
        _ => _PlaceOverview(place: place, openTimes: widget.section == 'times'),
      };
    },
  );
}

class _PlaceOverview extends ConsumerStatefulWidget {
  const _PlaceOverview({required this.place, required this.openTimes});
  final bool openTimes;
  final Venue place;
  @override
  ConsumerState<_PlaceOverview> createState() => _PlaceOverviewState();
}

class _PlaceOverviewState extends ConsumerState<_PlaceOverview> {
  final _bookingKey = GlobalKey();
  final _contactKey = GlobalKey();
  final _reviewsKey = GlobalKey();
  int _photo = 0;
  late bool _showTimes =
      widget.place.bookingType == 'slots' ||
      (widget.place.bookingType == 'both' &&
          (widget.openTimes || widget.place.packages.isEmpty));
  PlaceSlot? _slot;
  PlaceResource? _resource;
  final _photos = PageController();
  @override
  void initState() {
    super.initState();
    if (widget.openTimes && _showTimes) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scroll(_bookingKey);
      });
    }
  }

  @override
  void dispose() {
    _photos.dispose();
    super.dispose();
  }

  void _navigate(String section) =>
      context.push('/places/${widget.place.id}/$section', extra: widget.place);

  void _openPackage([PlacePackage? package]) {
    final place = widget.place;
    if (place.hasSinglePackage) {
      showBookingHandoff(context, place, package: place.packages.single);
      return;
    }
    context.push(
      Uri(
        path: '/places/${place.id}/packages',
        queryParameters: package == null ? null : {'packageId': package.id},
      ).toString(),
      extra: place,
    );
  }

  void _selectMode(bool times) {
    if (_showTimes == times) {
      _scroll(_bookingKey);
      return;
    }
    setState(() {
      _showTimes = times;
      _slot = null;
      _resource = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scroll(_bookingKey);
    });
  }

  void _scroll(GlobalKey key) {
    final target = key.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        alignment: .1,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.place;
    final favorite = ref.watch(favoriteProvider(p.id)).value ?? false;
    final comparison = ref.watch(comparisonProvider);
    final hoursNow = ref.watch(openingHoursClockProvider);
    final openNow = p.openingHours.isEmpty
        ? p.openNow
        : p.schedule.isOpenAt(hoursNow);
    final origin = ref.watch(locationPointProvider);
    final distance =
        p.distance ??
        (origin != null && p.point != null
            ? Geolocator.distanceBetween(
                    origin.latitude,
                    origin.longitude,
                    p.point!.latitude,
                    p.point!.longitude,
                  ) /
                  1000
            : null);
    final fromYou = distance == null
        ? null
        : context.l10n.distanceFromYou(formatDistance(distance, context.l10n));
    final location =
        [
          p.district,
          p.city,
        ].where((part) => part.isNotEmpty).join(context.l10n.formattedValue) +
        (fromYou == null ? '' : ' · $fromYou');
    final photos = p.photos.isEmpty ? [PlacePhoto(p.image, '')] : p.photos;
    final mixed = p.bookingType == 'both';
    final timed = mixed ? _showTimes : p.bookingType == 'slots';
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 330,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _photos,
                  itemCount: photos.length,
                  onPageChanged: (i) => setState(() => _photo = i),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _navigate('gallery'),
                    child: PlaceImage(photos[i].url),
                  ),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x47050F0B),
                          Color(0x14050F0B),
                          Color(0xF5050F0B),
                        ],
                        stops: [0, .35, 1],
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: MediaQuery.paddingOf(context).top + 16,
                  end: 22,
                  start: 22,
                  child: Row(
                    children: [
                      _round(
                        context.l10n.back,
                        'IconArrowRight',
                        () =>
                            context.canPop() ? context.pop() : context.go('/'),
                      ),
                      Expanded(
                        child: DetailText(
                          context.l10n.venueDetails,
                          bold: true,
                          color: Colors.white,
                          align: TextAlign.center,
                        ),
                      ),
                      _round(
                        favorite
                            ? context.l10n.removeFromFavourites
                            : context.l10n.addToFavourites,
                        'IconHeart',
                        () => togglePlaceFavorite(context, ref, p.id),
                        active: favorite,
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: 164,
                  start: 24,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      onTap: () => _scroll(_reviewsKey),
                      borderRadius: BorderRadius.circular(15),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            const PlaceIcon('IconStar', size: 16),
                            const SizedBox(width: 5),
                            DetailText(
                              p.rating == null
                                  ? context.l10n.newLabel
                                  : '${formatNumber(p.rating!, context.l10n.localeName)} · ${formatNumber(p.reviewCount, context.l10n.localeName)}',
                              size: 12,
                              bold: true,
                              color: AppColors.brand,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 212,
                  end: 24,
                  start: 24,
                  child: DetailText(
                    p.name,
                    size: 25,
                    bold: true,
                    color: Colors.white,
                  ),
                ),
                PositionedDirectional(
                  top: 258,
                  end: 24,
                  start: 24,
                  child: DetailText(
                    location,
                    size: 13,
                    color: Colors.white.withValues(alpha: .8),
                  ),
                ),
                PositionedDirectional(
                  bottom: 13,
                  end: 24,
                  child: Semantics(
                    button: true,
                    child: InkWell(
                      onTap: () => _navigate('gallery'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: [
                            const PlaceIcon('IconImage', size: 14),
                            const SizedBox(width: 5),
                            DetailText(
                              context.l10n.photos(
                                (formatNumber(
                                  p.imageCount,
                                  context.l10n.localeName,
                                )).toString(),
                                p.imageCount,
                              ),
                              size: 11,
                              bold: true,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: 10,
                  start: 24,
                  child: Row(
                    children: [
                      for (var i = 0; i < photos.length; i++)
                        Semantics(
                          label: context.l10n.photo((i + 1).toString()),
                          button: true,
                          selected: i == _photo,
                          child: InkWell(
                            onTap: () => _photos.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                            ),
                            child: SizedBox(
                              width: 36,
                              height: 32,
                              child: Center(
                                child: Container(
                                  width: i == _photo ? 28 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: i == _photo
                                        ? AppColors.lime
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: DetailCard(
                        color: AppColors.soft,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PlaceIcon('OpenStatusIndicator', size: 7),
                            const SizedBox(width: 6),
                            Flexible(
                              child: DetailText(
                                openNow
                                    ? context.l10n.openNow
                                    : context.l10n.closedNow,
                                size: 12,
                                color: AppColors.brand,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: DetailAction(
                        context.l10n.branches2,
                        icon: 'IconMapPin',
                        onTap: () => _navigate('branches'),
                      ),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const PlaceIcon('IconUserRound', size: 16),
                          const SizedBox(width: 4),
                          Flexible(
                            child: DetailText(
                              switch (p.section) {
                                'men' => context.l10n.forMen,
                                'women' => context.l10n.forWomen,
                                _ => context.l10n.forEveryone,
                              },
                              size: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: DetailAction(
                        comparison.length == 2
                            ? context.l10n.viewComparison
                            : comparison.any((place) => place.id == p.id)
                            ? context.l10n.continueComparison
                            : context.l10n.addToComparison,
                        icon: 'IconGitCompareArrows',
                        onTap: () {
                          ref.read(comparisonProvider.notifier).select(p);
                          context.push('/compare');
                        },
                      ),
                    ),
                    Expanded(
                      child: DetailAction(
                        context.l10n.contactTheVenue,
                        icon: 'IconMessageCircle',
                        onTap: () => _scroll(_contactKey),
                      ),
                    ),
                  ],
                ),
                DetailCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 5,
                    children: [
                      DetailText(
                        context.l10n.yourSpaceForYourFavouriteActivity,
                        size: 18,
                        bold: true,
                      ),
                      DetailText(
                        p.description.isEmpty
                            ? context.l10n.thisVenueHasnTAddedADescription
                            : p.description,
                        size: 13,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
                if (mixed) ...[
                  DetailText(
                    context.l10n.bookingModeTitle,
                    key: _bookingKey,
                    bold: true,
                    size: 20,
                  ),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.brand,
                      selectedBackgroundColor: AppColors.brand,
                      selectedForegroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    segments: [
                      ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.layers_outlined, size: 19),
                        label: Text(context.l10n.packages),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 19,
                        ),
                        label: Text(context.l10n.timedBooking2),
                      ),
                    ],
                    selected: {timed},
                    onSelectionChanged: (selection) =>
                        _selectMode(selection.single),
                  ),
                ] else
                  DetailCard(
                    key: _bookingKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 16,
                      children: [
                        DetailText(
                          '${p.category} · ${timed ? context.l10n.timedBooking2 : context.l10n.packages}',
                          bold: true,
                          size: 16,
                        ),
                        DetailText(
                          timed
                              ? context.l10n.chooseYourPreferredDayAndTime
                              : context.l10n.chooseTheRightPackageForYou,
                        ),
                      ],
                    ),
                  ),
                if (timed)
                  PlaceTimeBooking(
                    place: p,
                    onSelectionChanged: (resource, slot) => setState(() {
                      _resource = resource;
                      _slot = slot;
                    }),
                  )
                else ...[
                  DetailSection(
                    context.l10n.packagesAndPrices,
                    action: p.packages.isEmpty || p.hasSinglePackage
                        ? null
                        : context.l10n.allPackages,
                    onTap: _openPackage,
                  ),
                  if (p.packages.isEmpty)
                    DetailFeedback(context.l10n.noPackagesAvailable)
                  else ...[
                    DetailCard(
                      onTap: () => _openPackage(p.packages.first),
                      color: AppColors.lime,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 7,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DetailText(
                                  p.packages.first.name,
                                  size: 17,
                                  bold: true,
                                ),
                              ),
                              DetailText(
                                context.l10n.popularChoice,
                                size: 11,
                                bold: true,
                                color: AppColors.brand,
                              ),
                            ],
                          ),
                          DetailText(
                            p.packages.first.priceLabel(context.l10n),
                            size: 28,
                            bold: true,
                            color: AppColors.brand,
                          ),
                          if (p.packages.first.description.isNotEmpty)
                            DetailText(
                              p.packages.first.description,
                              size: 12,
                              color: AppColors.muted,
                            ),
                          DetailAction(
                            p.hasSinglePackage
                                ? context.l10n.continueBooking
                                : context.l10n.chooseThisPackage,
                            primary: true,
                            onTap: () => _openPackage(p.packages.first),
                          ),
                        ],
                      ),
                    ),
                    if (p.packages.length > 1)
                      Row(
                        spacing: 10,
                        children: [
                          for (final pack in p.packages.skip(1).take(2))
                            Expanded(
                              child: DetailCard(
                                onTap: () => _openPackage(pack),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    DetailText(
                                      pack.name,
                                      size: 12,
                                      color: AppColors.muted,
                                    ),
                                    DetailText(
                                      pack.priceLabel(context.l10n),
                                      size: 17,
                                      bold: true,
                                      color: AppColors.brand,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ],
                DetailSection(
                  context.l10n.everythingYouNeed,
                  action: context.l10n.allFacilities,
                  onTap: () => _navigate('facilities'),
                ),
                if (p.amenities.isEmpty)
                  DetailFeedback(context.l10n.noFacilitiesAddedYet)
                else
                  Row(
                    spacing: 8,
                    children: [
                      for (final amenity in p.amenities.take(4))
                        Expanded(
                          child: DetailCard(
                            onTap: () => _navigate('facilities'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3,
                              vertical: 12,
                            ),
                            child: Column(
                              spacing: 7,
                              children: [
                                AmenityIcon(
                                  p.amenityDetails
                                      .where((a) => a.name == amenity)
                                      .firstOrNull
                                      ?.icon,
                                ),
                                DetailText(
                                  amenity,
                                  size: 10,
                                  align: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                DetailSection(
                  context.l10n.locationAndBranches,
                  action: context.l10n.viewMap,
                  onTap: () => openPlaceLink(context, directionsLink(p)),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Material(
                    color: AppColors.soft,
                    child: InkWell(
                      onTap: () => openPlaceLink(context, directionsLink(p)),
                      child: SizedBox(
                        height: 120,
                        child: Stack(
                          children: [
                            PositionedDirectional(
                              end: -97.58,
                              top: -55,
                              width: 242,
                              height: 277,
                              child: Center(
                                child: Transform.rotate(
                                  angle: 14 * 3.141592653589793 / 180,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: Image.asset(
                                      'assets/design/place_imgTiltedGoogleMap.png',
                                      width: 190,
                                      height: 238,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.soft,
                                      AppColors.soft,
                                      Color(0x00EAF1E7),
                                    ],
                                    stops: [0, .5, 1],
                                    begin: AlignmentDirectional.centerStart,
                                    end: AlignmentDirectional.centerEnd,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 5,
                                children: [
                                  DetailText(
                                    [p.district, p.city]
                                        .where((v) => v.isNotEmpty)
                                        .join(context.l10n.formattedValue),
                                    size: 18,
                                    bold: true,
                                  ),
                                  if (fromYou != null)
                                    DetailText(
                                      fromYou,
                                      size: 12,
                                      color: AppColors.muted,
                                    ),
                                  DetailText(
                                    context.l10n.directionsToTheVenue,
                                    size: 13,
                                    bold: true,
                                    color: AppColors.brand,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                DetailCard(
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => _navigate('branches'),
                        child: Row(
                          children: [
                            Expanded(
                              child: DetailText(
                                context.l10n.venueBranches,
                                bold: true,
                              ),
                            ),
                            PlaceIcon('IconChevronLeft', size: 16),
                          ],
                        ),
                      ),
                      const Divider(color: AppColors.line, height: 24),
                      TodayWorkingHours(place: p),
                    ],
                  ),
                ),
                DetailSection(
                  context.l10n.visitorReviews,
                  key: _reviewsKey,
                  action: context.l10n.viewAll,
                  onTap: () => context.push('/places/${p.id}/reviews'),
                ),
                DetailCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Row(
                        spacing: 16,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                DetailText(
                                  context.l10n.experiencesThatMakeADifference,
                                  size: 16,
                                  bold: true,
                                ),
                                DetailText(
                                  context.l10n.basedOnReviews(
                                    (formatNumber(
                                      p.reviewCount,
                                      context.l10n.localeName,
                                    )).toString(),
                                  ),
                                  size: 12,
                                  color: AppColors.muted,
                                ),
                              ],
                            ),
                          ),
                          DetailText(
                            p.rating == null
                                ? '—'
                                : formatNumber(
                                    p.rating!,
                                    context.l10n.localeName,
                                  ),
                            size: 32,
                            bold: true,
                            color: AppColors.brand,
                          ),
                        ],
                      ),
                      if (p.reviewPreview.isNotEmpty)
                        DetailText(
                          '«${p.reviewPreview}»',
                          size: 13,
                          color: AppColors.muted,
                        ),
                      if (p.reviewCount == 0)
                        DetailText(
                          context.l10n.beTheFirstToShareYourExperience,
                          size: 13,
                          color: AppColors.muted,
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () =>
                                  context.push('/places/${p.id}/reviews'),
                              child: DetailText(
                                context.l10n.viewAllReviews,
                                size: 13,
                                bold: true,
                                color: AppColors.brand,
                              ),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 20),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => requireAuth(
                              context,
                              () => context.push(
                                '/places/${p.id}/reviews/write',
                                extra: p.name,
                              ),
                            ),
                            child: DetailText(
                              context.l10n.writeAReview,
                              size: 13,
                              bold: true,
                              color: AppColors.brand,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  key: _contactKey,
                  spacing: 10,
                  children: [
                    Expanded(
                      child: DetailAction(
                        context.l10n.whatsapp,
                        icon: 'IconMessageCircle1',
                        onTap: p.whatsapp.isEmpty
                            ? null
                            : () => openPlaceLink(
                                context,
                                Uri.https(
                                  'wa.me',
                                  '/${p.whatsapp.replaceAll(RegExp(r'[^0-9]'), '')}',
                                ),
                              ),
                      ),
                    ),
                    Expanded(
                      child: DetailAction(
                        context.l10n.callTheVenue,
                        icon: 'IconPhone',
                        onTap: p.phone.isEmpty
                            ? null
                            : () => openPlaceLink(
                                context,
                                Uri(scheme: 'tel', path: p.phone),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.center,
              children: [
                for (final child in previous) IgnorePointer(child: child),
                ?current,
              ],
            ),
            child: _bookingFooter(context),
          ),
        ),
      ),
    );
  }

  Widget _modeAction({required bool times}) {
    final l = context.l10n;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'ThmanyahSans',
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
      onPressed: () => _selectMode(times),
      icon: Icon(
        times ? Icons.calendar_month_outlined : Icons.layers_outlined,
        size: 19,
      ),
      label: Text(
        times ? l.bookTime : l.choosePackage,
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _bookingFooter(BuildContext context) {
    final place = widget.place;
    final l = context.l10n;
    final slot = _slot;
    final resource = _resource;
    if (slot != null && resource != null) {
      return Row(
        key: ValueKey(slot),
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DetailText(
                  '${slot.timeLabel(l)} — ${membershipTime(slot.end, l)}',
                  size: 13,
                  color: AppColors.muted,
                ),
                DetailText(
                  l.sar2(formatNumber(slot.price, l.localeName)),
                  size: 18,
                  bold: true,
                  color: AppColors.brand,
                ),
              ],
            ),
          ),
          Expanded(
            child: DetailAction(
              l.continueBooking,
              primary: true,
              onTap: () => showBookingHandoff(
                context,
                place,
                slot: slot,
                resource: resource,
              ),
            ),
          ),
        ],
      );
    }
    if (place.bookingType == 'both') {
      return Row(
        key: const ValueKey('booking-modes'),
        spacing: 12,
        children: [
          Expanded(child: _modeAction(times: false)),
          Expanded(child: _modeAction(times: true)),
        ],
      );
    }
    if (place.bookingType == 'slots') {
      return SizedBox(
        width: double.infinity,
        child: DetailAction(
          l.chooseDateAndTime,
          primary: true,
          onTap: () => _selectMode(true),
        ),
      );
    }
    return Row(
      spacing: 22,
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!place.hasSinglePackage)
                DetailText(l.from, size: 11, color: AppColors.muted),
              DetailText(
                place.priceLabel(l),
                size: 18,
                bold: true,
                color: AppColors.brand,
              ),
            ],
          ),
        ),
        Expanded(
          child: DetailAction(
            place.hasSinglePackage ? l.continueBooking : l.chooseYourPackage,
            primary: true,
            onTap: place.packages.isEmpty ? null : _openPackage,
          ),
        ),
      ],
    );
  }

  Widget _round(
    String label,
    String asset,
    VoidCallback onTap, {
    bool active = false,
  }) => SizedBox(
    width: 38,
    height: 38,
    child: Material(
      color: active ? AppColors.lime : Colors.white,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: label,
        onPressed: onTap,
        padding: EdgeInsets.zero,
        icon: PlaceIcon(asset, size: 20),
      ),
    ),
  );
}
