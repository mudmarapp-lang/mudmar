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
      const SnackBar(content: Text('تعذر فتح الرابط. حاول مرة أخرى.')),
    );
  }
}

Uri directionsLink(Venue place) => Uri.https('www.google.com', '/maps/dir/', {
  'api': '1',
  'destination': place.point == null
      ? '${place.address} ${place.city}'
      : '${place.point!.latitude},${place.point!.longitude}',
});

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
      if (snapshot.hasError) {
        return DiscoveryShell(
          navigation: false,
          child: Column(
            children: [
              const PageHeading('تفاصيل المكان'),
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
        'packages' => PlacePackagesScreen(place: place),
        'gallery' => PlaceGalleryScreen(place: place),
        'branches' => PlaceBranchesScreen(place: place),
        'facilities' => PlaceFacilitiesScreen(place: place),
        _ => _PlaceOverview(place: place),
      };
    },
  );
}

class _PlaceOverview extends ConsumerStatefulWidget {
  const _PlaceOverview({required this.place});
  final Venue place;
  @override
  ConsumerState<_PlaceOverview> createState() => _PlaceOverviewState();
}

class _PlaceOverviewState extends ConsumerState<_PlaceOverview> {
  final _bookingKey = GlobalKey();
  final _contactKey = GlobalKey();
  final _reviewsKey = GlobalKey();
  int _photo = 0;
  PlaceSlot? _slot;
  PlaceResource? _resource;
  final _photos = PageController();
  @override
  void dispose() {
    _photos.dispose();
    super.dispose();
  }

  void _navigate(String section) =>
      context.push('/places/${widget.place.id}/$section', extra: widget.place);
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
    final location =
        [p.district, p.city].where((part) => part.isNotEmpty).join('، ') +
        (distance == null ? '' : ' · ${arabicNumber(distance)} كم من موقعك');
    final photos = p.photos.isEmpty ? [PlacePhoto(p.image, '')] : p.photos;
    final timed = p.bookingType == 'slots';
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
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 16,
                  left: 22,
                  right: 22,
                  child: Row(
                    children: [
                      _round(
                        'رجوع',
                        'IconArrowRight',
                        () =>
                            context.canPop() ? context.pop() : context.go('/'),
                      ),
                      const Expanded(
                        child: DetailText(
                          'تفاصيل المكان',
                          bold: true,
                          color: Colors.white,
                          align: TextAlign.center,
                        ),
                      ),
                      _round(
                        favorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                        'IconHeart',
                        () => togglePlaceFavorite(context, ref, p.id),
                        active: favorite,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 164,
                  right: 24,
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
                                  ? 'جديد'
                                  : '${arabicNumber(p.rating!)} · ${arabicNumber(p.reviewCount)}',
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
                Positioned(
                  top: 212,
                  left: 24,
                  right: 24,
                  child: DetailText(
                    p.name,
                    size: 25,
                    bold: true,
                    color: Colors.white,
                  ),
                ),
                Positioned(
                  top: 258,
                  left: 24,
                  right: 24,
                  child: DetailText(
                    location,
                    size: 13,
                    color: Colors.white.withValues(alpha: .8),
                  ),
                ),
                Positioned(
                  bottom: 13,
                  left: 24,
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
                              '${arabicNumber(p.imageCount)} صورة',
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
                Positioned(
                  bottom: 10,
                  right: 24,
                  child: Row(
                    children: [
                      for (var i = 0; i < photos.length; i++)
                        Semantics(
                          label: 'صورة ${i + 1}',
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
                                openNow ? 'مفتوح الآن' : 'مغلق الآن',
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
                        'الفروع',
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
                                'men' => 'للرجال',
                                'women' => 'للنساء',
                                _ => 'للجميع',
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
                            ? 'عرض المقارنة'
                            : comparison.any((place) => place.id == p.id)
                            ? 'متابعة المقارنة'
                            : 'إضافة للمقارنة',
                        icon: 'IconGitCompareArrows',
                        onTap: () {
                          ref.read(comparisonProvider.notifier).select(p);
                          context.push('/compare');
                        },
                      ),
                    ),
                    Expanded(
                      child: DetailAction(
                        'تواصل مع المكان',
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
                      const DetailText(
                        'مساحتك لنشاطك المفضّل',
                        size: 18,
                        bold: true,
                      ),
                      DetailText(
                        p.description.isEmpty
                            ? 'لم يضف المكان وصفًا بعد.'
                            : p.description,
                        size: 13,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
                DetailCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      DetailText(
                        '${p.category} · ${timed
                            ? 'حجز موعد'
                            : p.bookingType == 'both'
                            ? 'باقات وحجز موعد'
                            : 'باقات'}',
                        bold: true,
                        size: 16,
                      ),
                      DetailText(
                        timed
                            ? 'اختر اليوم والفترة المناسبة لك'
                            : 'اختر الباقة المناسبة لك',
                      ),
                    ],
                  ),
                ),
                if (timed)
                  PlaceTimeBooking(
                    key: _bookingKey,
                    place: p,
                    onSelectionChanged: (resource, slot) => setState(() {
                      _resource = resource;
                      _slot = slot;
                    }),
                  )
                else ...[
                  DetailSection(
                    'الباقات والأسعار',
                    key: _bookingKey,
                    action: 'كل الباقات',
                    onTap: () => _navigate('packages'),
                  ),
                  if (p.packages.isEmpty)
                    const DetailFeedback('لا توجد باقات متاحة حاليًا')
                  else ...[
                    DetailCard(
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
                              const DetailText(
                                'الأكثر اختيارًا',
                                size: 11,
                                bold: true,
                                color: AppColors.brand,
                              ),
                            ],
                          ),
                          DetailText(
                            p.packages.first.priceLabel,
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
                            'اختيار هذه الباقة',
                            primary: true,
                            onTap: () => _navigate('packages'),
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
                                onTap: () => _navigate('packages'),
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
                                      pack.priceLabel,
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
                  if (p.bookingType == 'both') PlaceTimeBooking(place: p),
                ],
                DetailSection(
                  'كل ما تحتاجه',
                  action: 'كل المرافق',
                  onTap: () => _navigate('facilities'),
                ),
                if (p.amenities.isEmpty)
                  const DetailFeedback('لم تُضف مرافق بعد')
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
                                PlaceIcon(amenityIcon(amenity), size: 22),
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
                  'الموقع والفروع',
                  action: 'عرض الخريطة',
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
                            Positioned(
                              left: -97.58,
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
                                    begin: Alignment.centerRight,
                                    end: Alignment.centerLeft,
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
                                    [
                                      p.district,
                                      p.city,
                                    ].where((v) => v.isNotEmpty).join('، '),
                                    size: 18,
                                    bold: true,
                                  ),
                                  if (distance != null)
                                    DetailText(
                                      '${arabicNumber(distance)} كم من موقعك',
                                      size: 12,
                                      color: AppColors.muted,
                                    ),
                                  const DetailText(
                                    'الاتجاهات إلى المكان',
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
                        child: const Row(
                          children: [
                            Expanded(
                              child: DetailText('فروع المكان', bold: true),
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
                  'تقييمات الزوار',
                  key: _reviewsKey,
                  action: 'عرض الكل',
                  onTap: () => context.push('/places/${p.id}/reviews'),
                ),
                DetailCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const DetailText(
                                  'تجارب تصنع الفرق',
                                  size: 16,
                                  bold: true,
                                ),
                                DetailText(
                                  'بناءً على ${arabicNumber(p.reviewCount)} تقييمًا',
                                  size: 12,
                                  color: AppColors.muted,
                                ),
                              ],
                            ),
                          ),
                          DetailText(
                            p.rating == null ? '—' : arabicNumber(p.rating!),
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
                        const DetailText(
                          'كن أول من يشارك تجربته',
                          size: 13,
                          color: AppColors.muted,
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () =>
                                  context.push('/places/${p.id}/reviews'),
                              child: const DetailText(
                                'عرض كل التقييمات',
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
                            child: const DetailText(
                              'اكتب تجربتك',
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
                        'واتساب',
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
                        'اتصل بالمكان',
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
          child: Row(
            spacing: 22,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DetailText(
                      'يبدأ من',
                      size: 11,
                      color: AppColors.muted,
                    ),
                    DetailText(
                      timed
                          ? (_slot == null
                                ? 'اختر وقتك'
                                : '${arabicNumber(_slot!.price)} ر.س')
                          : p.priceLabel,
                      size: 18,
                      bold: true,
                      color: AppColors.brand,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: DetailAction(
                  timed ? 'متابعة الحجز' : 'اختر باقتك',
                  primary: true,
                  onTap: timed
                      ? (_slot == null
                            ? null
                            : () => showBookingHandoff(
                                context,
                                p,
                                slot: _slot,
                                resource: _resource,
                              ))
                      : p.packages.isEmpty
                      ? null
                      : () => _navigate('packages'),
                ),
              ),
            ],
          ),
        ),
      ),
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

String amenityIcon(String name) =>
    name.contains('مسبح') || name.contains('ساونا')
    ? 'IconWaves'
    : name.contains('ساعة')
    ? 'IconClock1'
    : name.contains('مدرب')
    ? 'IconUserRound1'
    : 'IconDumbbell';
