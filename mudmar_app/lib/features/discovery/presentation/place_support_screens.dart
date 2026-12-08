import '../../auth/auth_sheet.dart';
import 'package:flutter/material.dart';
import '../../memberships/checkout_screen.dart';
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
    this.empty = 'لا توجد بيانات متاحة حاليًا',
  });
  final DetailFeed<T> feed;
  final Widget Function(T item) itemBuilder;
  final Widget? header, footer;
  final String empty;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: feed,
    builder: (context, _) => NotificationListener<ScrollNotification>(
      onNotification: (event) {
        if (event.metrics.extentAfter < 240 && !feed.failed) feed.more();
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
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
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (feed.failed) {
              return DetailFeedback('تعذر تحميل البيانات', retry: feed.more);
            }
            if (feed.items.isEmpty) return DetailFeedback(empty);
            if (feed.nextPage != null) {
              return TextButton(
                onPressed: feed.more,
                child: const Text('عرض المزيد'),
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

class PlacePackagesScreen extends ConsumerStatefulWidget {
  const PlacePackagesScreen({super.key, required this.place});
  final Venue place;
  @override
  ConsumerState<PlacePackagesScreen> createState() =>
      _PlacePackagesScreenState();
}

class _PlacePackagesScreenState extends ConsumerState<PlacePackagesScreen> {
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
        _selected ??= _feed.items.firstOrNull;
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
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          PageHeading('اختر باقتك', subtitle: widget.place.name),
          Expanded(
            child: DetailFeedList(
              feed: _feed,
              header: const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: DetailText('اختر الباقة المناسبة لك', bold: true),
              ),
              itemBuilder: (pack) => Semantics(
                selected: _selected?.id == pack.id,
                button: true,
                child: DetailCard(
                  selected: _selected?.id == pack.id,
                  color: _selected?.id == pack.id
                      ? AppColors.soft
                      : Colors.white,
                  onTap: () => setState(() => _selected = pack),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    spacing: 5,
                    children: [
                      Row(
                        children: [
                          PlaceIcon(
                            _selected?.id == pack.id ? 'Radio' : 'Radio1',
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DetailText(pack.name, bold: true, size: 16),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: DetailText(
                              pack.priceLabel,
                              size: 20,
                              bold: true,
                              color: AppColors.brand,
                            ),
                          ),
                          Expanded(
                            child: DetailText(
                              pack.equivalent,
                              size: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  if (_selected?.description.isNotEmpty ?? false) ...[
                    const DetailText('تشمل الباقة', bold: true),
                    for (final benefit
                        in _selected!.description
                            .split(RegExp(r' · |\n'))
                            .where((v) => v.trim().isNotEmpty))
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const PlaceIcon('IconCheck', size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DetailText(
                              benefit,
                              size: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                  ],
                  const DetailText(
                    'الأسعار قابلة للتحديث. يؤكد المكان السعر النهائي وتفاصيل الباقة قبل التفعيل.',
                    size: 11,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Row(
              children: [
                Expanded(
                  child: DetailText(
                    _selected == null
                        ? 'اختر باقة للمتابعة'
                        : 'الإجمالي لـ ${_selected!.name}',
                    size: 12,
                    color: AppColors.muted,
                  ),
                ),
                DetailText(
                  _selected?.priceLabel ?? '—',
                  size: 20,
                  bold: true,
                  color: AppColors.brand,
                ),
              ],
            ),
            SizedBox(
              width: double.infinity,
              child: DetailAction(
                _selected == null ? 'متابعة' : 'متابعة · ${_selected!.name}',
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
    ),
  );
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
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.paper,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            const DetailText('اختيارك للحجز', size: 22, bold: true),
            DetailText(place.name, size: 16, bold: true),
            DetailText(
              package?.name ??
                  '${resource?.name ?? ''} · ${slot?.timeLabel ?? ''}',
            ),
            DetailText(
              package?.priceLabel ?? '${arabicNumber(slot?.price ?? 0)} ر.س',
              size: 24,
              bold: true,
              color: AppColors.brand,
            ),
            const DetailText(
              'لم يتم تأكيد الحجز. إتمام الحجز سيكون متاحًا مع قسم الحجوزات.',
              size: 13,
              color: AppColors.muted,
            ),
            DetailAction(
              'العودة للاختيار',
              primary: true,
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    ),
  );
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
        const PageHeading('صور المكان'),
        Expanded(
          child: ListenableBuilder(
            listenable: _feed,
            builder: (context, _) {
              if (_feed.items.isEmpty) {
                return _feed.loading
                    ? const Center(child: CircularProgressIndicator())
                    : DetailFeedback(
                        _feed.failed
                            ? 'تعذر تحميل الصور'
                            : 'لم يضف المكان صورًا بعد',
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
                    '${arabicNumber(_index + 1)} من ${arabicNumber(_feed.total)}${_feed.items[_index].caption.isEmpty ? '' : ' · ${_feed.items[_index].caption}'}',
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
                        label: 'صورة ${i + 1}',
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
                  const DetailText(
                    'مرّر لاستعراض الصور',
                    size: 12,
                    color: AppColors.muted,
                  ),
                  if (_feed.failed)
                    DetailFeedback(
                      'تعذر تحميل المزيد من الصور',
                      retry: _feed.more,
                    ),
                  if (_feed.loading)
                    const Center(child: CircularProgressIndicator()),
                  if (_index == _feed.items.length - 1 &&
                      _feed.nextPage != null &&
                      !_feed.loading)
                    TextButton(
                      onPressed: _feed.more,
                      child: const Text('عرض المزيد من الصور'),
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
            'فروع المكان',
            subtitle:
                '${arabicNumber(_feed.total)} فروع${ref.read(locationPointProvider) == null ? '' : ' · مرتبة حسب المسافة'}',
          ),
        ),
        Expanded(
          child: DetailFeedList(
            feed: _feed,
            header: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DetailAction(
                'شاهد الفروع على الخريطة',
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
                          '${arabicNumber(branch.distance!)} كم',
                          size: 12,
                          bold: true,
                          color: AppColors.brand,
                        ),
                    ],
                  ),
                  DetailText(branch.address, size: 12, color: AppColors.muted),
                  TodayWorkingHours(place: branch),
                  DetailAction(
                    'الاتجاهات',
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
    'التدريب والعافية': ['مدرب', 'تغذ', 'حصص', 'تدريب', 'لياقة', 'مقاومة'],
    'الاسترخاء': ['مسبح', 'ساونا', 'بخار', 'جاكوزي'],
    'راحتك في المكان': ['خزائن', 'دش', 'مناشف', 'تكييف'],
    'الخدمات': ['واي', 'مواقف', 'مقهى', 'مصعد', 'ساعة'],
    'مساحات للجميع': ['رجال', 'نساء', 'عائلي'],
    'إمكانية الوصول': ['إعاقة', 'صلاة', 'وصول'],
  };
  @override
  Widget build(BuildContext context) {
    final groups = <String, List<String>>{};
    for (final amenity in place.amenities) {
      final group =
          _groups.entries
              .where((e) => e.value.any(amenity.contains))
              .firstOrNull
              ?.key ??
          'مرافق أخرى';
      groups.putIfAbsent(group, () => []).add(amenity);
    }
    return DiscoveryShell(
      navigation: false,
      child: Column(
        children: [
          const PageHeading('مرافق تدعم تمرينك'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
                DetailText(place.name, size: 16, bold: true),
                const SizedBox(height: 16),
                for (final group
                    in [..._groups.keys, 'مرافق أخرى']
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
                          DetailText(group.key, size: 15, bold: true),
                          DetailText(
                            group.value.join(' · '),
                            size: 12,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (groups.isEmpty)
                  const DetailFeedback('لم يضف المكان مرافق بعد'),
                const DetailText(
                  'تُعرض المرافق المتوفرة في هذا المكان فقط.',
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
