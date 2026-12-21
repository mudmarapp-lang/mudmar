import '../../core/design/shimmer.dart';
import '../../l10n/localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/discovery_controller.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import 'compare_controller.dart';

class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key, this.initialVenues = const []});
  final List<Venue> initialVenues;
  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  bool choosing = false;
  bool initializing = false;

  @override
  void initState() {
    super.initState();
    initializing = widget.initialVenues.isNotEmpty;
    if (initializing) {
      // Seed after the destination has subscribed, so auto-disposal cannot
      // discard selections during the navigation transition.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(comparisonProvider.notifier).replace(widget.initialVenues);
        setState(() => initializing = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(comparisonProvider);
    if (initializing) {
      return const DiscoveryShell(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: SkeletonRows(count: 5, thumbnail: true),
        ),
      );
    }
    final picker = choosing || items.length == 1;
    return DiscoveryShell(
      child: Column(
        children: [
          PageHeading(
            bottomPadding: 13,
            picker
                ? context.l10n.chooseTwoClubsToCompare
                : items.length == 2
                ? context.l10n.compareYourNextPlace
                : context.l10n.compare,
            subtitle: picker
                ? context.l10n.addAClubOrQuicklyReplaceYour
                : items.length == 2
                ? context.l10n.allTheDetailsThatMatterSideBy
                : context.l10n.aClearerChoiceWithTwoClubs,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: picker
                  ? ComparisonPicker(
                      onSelected: () => setState(() => choosing = false),
                    )
                  : items.isEmpty
                  ? _ComparisonIntro(
                      onStart: () => setState(() => choosing = true),
                    )
                  : ComparisonResults(
                      onChange: () => setState(() => choosing = true),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonIntro extends StatelessWidget {
  const _ComparisonIntro({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: (MediaQuery.sizeOf(context).height * .28).clamp(
              160.0,
              260.0,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (final photo in [
                      '25_1327_imgGymPhoto',
                      '4_43_imgGymPhoto1',
                    ])
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            'assets/design/$photo.png',
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.lime,
                    border: Border.all(color: AppColors.paper, width: 5),
                  ),
                  child: const Icon(
                    Icons.compare_arrows_rounded,
                    size: 34,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          Text(
            strings.compareBeforeYouChoose,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            strings.pricesFacilitiesAndRatingsSideBySide,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.7,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (icon, label) in [
                (Icons.sell_outlined, strings.packagePrice),
                (Icons.fitness_center_rounded, strings.facilities),
                (Icons.star_outline_rounded, strings.rating),
              ])
                Expanded(
                  child: Column(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.soft,
                        foregroundColor: AppColors.brand,
                        radius: 24,
                        child: Icon(icon),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.add_rounded, size: 23),
            label: Text(strings.chooseTheFirstPlace),
          ),
        ],
      ),
    );
  }
}

class ComparisonPicker extends ConsumerStatefulWidget {
  const ComparisonPicker({super.key, required this.onSelected, this.slot});
  final VoidCallback onSelected;
  final int? slot;
  @override
  ConsumerState<ComparisonPicker> createState() => _ComparisonPickerState();
}

class _ComparisonPickerState extends ConsumerState<ComparisonPicker> {
  final search = TextEditingController();
  final scroll = ScrollController();
  Timer? debounce;
  List<Venue> items = [];
  int? nextPage = 1;
  int generation = 0;
  bool loading = false;
  Object? error;
  String query = '';
  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 180 && !loading && error == null) {
        _load();
      }
    });
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      generation++;
      nextPage = 1;
      items = [];
    }
    if ((!reset && loading) || nextPage == null) return;
    final request = generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final page = await ref
          .read(venueRepositoryProvider)
          .searchPage(
            VenueQuery(text: query, sort: VenueSort.rating),
            page: nextPage!,
            perPage: 10,
          );
      if (!mounted || request != generation) return;
      setState(() {
        items = {
          for (final v in [...items, ...page.items]) v.id: v,
        }.values.toList();
        nextPage = page.nextPage;
        loading = false;
      });
    } catch (e) {
      if (mounted && request == generation) {
        setState(() {
          error = e;
          loading = false;
        });
      }
    }
  }

  void _search(String value) {
    debounce?.cancel();
    // Invalidate an in-flight response immediately, before the debounce ends.
    generation++;
    setState(() {
      items = [];
      loading = true;
      error = null;
    });
    debounce = Timer(const Duration(milliseconds: 300), () {
      query = value.trim();
      _load(reset: true);
    });
  }

  Future<void> _editSlot(int slot) async {
    await _replace(context, slot);
    if (mounted) widget.onSelected();
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(comparisonProvider);
    final current = widget.slot == null
        ? selected.firstOrNull
        : selected[widget.slot!];
    final candidates =
        (selected.length == 2 && widget.slot == null ? <Venue>[] : items)
            .where((v) => !selected.any((s) => s.id == v.id))
            .toList();
    return CustomScrollView(
      controller: scroll,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (current != null) ...[
                _Candidate(
                  current,
                  selected: true,
                  onTap: () {
                    if (widget.slot == null) _editSlot(0);
                  },
                ),
                const SizedBox(height: 14),
              ],
              if (widget.slot == null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selected.isEmpty
                            ? context.l10n.addTheFirstPlace
                            : selected.length == 2
                            ? context.l10n.changeYourChoice
                            : context.l10n.addTheSecondPlace,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brand,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        selected.isEmpty
                            ? context.l10n.chooseThePlaceYouDLikeTo
                            : context.l10n.yourChoiceIsSavedChooseTheOther,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (selected.length == 2)
                        Row(
                          children: [
                            for (var i = 0; i < 2; i++)
                              Expanded(
                                child: TextButton(
                                  onPressed: () => _editSlot(i),
                                  child: Text(
                                    context.l10n.change2(
                                      (selected[i].name).toString(),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                maxLength: 100,
                controller: search,
                onChanged: _search,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: context.l10n.searchByVenueOrNeighbourhood,
                  hintStyle: const TextStyle(fontSize: 14),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(16),
                    child: DesignAsset('compare_search', size: 20),
                  ),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : TextButton(
                          onPressed: () {
                            search.clear();
                            _search('');
                          },
                          child: Text(context.l10n.clear),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              if (widget.slot != null)
                Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    context.l10n.suggestedAlternatives,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
        SliverList.builder(
          itemCount: candidates.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _Candidate(
              candidates[index],
              onTap: () {
                ref
                    .read(comparisonProvider.notifier)
                    .select(candidates[index], slot: widget.slot);
                widget.onSelected();
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            children: [
              if (loading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: SkeletonRows(
                    count: candidates.isEmpty ? 3 : 1,
                    thumbnail: true,
                  ),
                ),
              if (error != null)
                DetailFeedback(
                  context.l10n.unableToLoadPlaces3,
                  retry: () => _load(),
                ),
              if (!loading &&
                  error == null &&
                  candidates.isEmpty &&
                  selected.length < 2)
                DetailFeedback(context.l10n.noMatchingPlacesTryAnotherSearch),
              if (!loading && error == null && nextPage != null)
                TextButton(
                  onPressed: () => _load(),
                  child: Text(context.l10n.loadMore),
                ),
              Text(
                context.l10n.choosingAPlaceOpensTheComparison,
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _replace(BuildContext context, int slot) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.paper,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: 600,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.replace(
                          (slot == 0
                                  ? context.l10n.firstPlace
                                  : context.l10n.secondPlace)
                              .toString(),
                        ),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const DesignAsset('compare_close', size: 16),
                    ),
                  ],
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    context.l10n.yourChoiceInTheOtherSlotWill,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ComparisonPicker(
                    slot: slot,
                    onSelected: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

class _Candidate extends StatelessWidget {
  const _Candidate(this.place, {required this.onTap, this.selected = false});
  final Venue place;
  final VoidCallback onTap;
  final bool selected;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      key: ValueKey('select-place-${place.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: SizedBox(
                width: 66,
                height: 66,
                child: PlaceImage(place.image),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${place.name} — ${place.district}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    selected
                        ? context.l10n.currentPlace(
                            (place.priceLabel(context.l10n)).toString(),
                          )
                        : '${place.ratingLabel(context.l10n)} · ${place.priceLabel(context.l10n)}',
                    maxLines: 2,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: DesignAsset(
                  selected ? 'compare_check' : 'compare_plus',
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ComparisonResults extends ConsumerWidget {
  const ComparisonResults({super.key, required this.onChange});
  final VoidCallback onChange;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(comparisonProvider);
    final details = [
      for (final p in selected) ref.watch(comparisonDetailsProvider(p.id)),
    ];
    if (details.any((d) => d.hasError)) {
      return DetailFeedback(
        context.l10n.unableToLoadComparisonDetails,
        retry: () {
          for (final p in selected) {
            ref.invalidate(comparisonDetailsProvider(p.id));
          }
        },
      );
    }
    if (details.any((d) => !d.hasValue)) {
      return const SingleChildScrollView(
        child: Shimmer(
          child: Column(
            spacing: 14,
            children: [
              Row(
                spacing: 12,
                children: [
                  Expanded(child: SkeletonBlock(156)),
                  Expanded(child: SkeletonBlock(156)),
                ],
              ),
              SkeletonBlock(56),
              SkeletonBlock(56),
              SkeletonBlock(56),
            ],
          ),
        ),
      );
    }
    final a = details[0].requireValue.place;
    final b = details[1].requireValue.place;
    final places = [a, b];
    final comparablePrice =
        a.price != null &&
        b.price != null &&
        a.priceUnit.isNotEmpty &&
        a.pricePeriod != 'package' &&
        a.pricePeriod == b.pricePeriod;
    bool? allDay(Venue p) => p.openingHours.isEmpty
        ? null
        : List.generate(
            7,
            (day) => day,
          ).every((day) => p.schedule.on(day).any((period) => period.allDay));
    bool amenity(Venue p, String name) => p.amenities.any(
      (value) => value.toLowerCase().contains(name.toLowerCase()),
    );
    final rows = <({String label, List<String> values, List<bool> highlights})>[
      (
        label: comparablePrice && a.pricePeriod == '30'
            ? context.l10n.monthlyPrice
            : context.l10n.packagePrice,
        values: [
          for (final p in places)
            comparablePrice && p.pricePeriod == '30'
                ? context.l10n.sar2(
                    (formatNumber(
                      p.price!,
                      context.l10n.localeName,
                    )).toString(),
                  )
                : p.priceLabel(context.l10n),
        ],
        highlights: [
          comparablePrice && a.price! < b.price!,
          comparablePrice && b.price! < a.price!,
        ],
      ),
      (
        label: context.l10n.rating,
        values: [
          for (final p in places)
            p.rating == null
                ? context.l10n.noReviews
                : context.l10n.outOf(
                    (formatNumber(
                      p.rating!,
                      context.l10n.localeName,
                    )).toString(),
                  ),
        ],
        highlights: [
          a.rating != null && b.rating != null && a.rating! > b.rating!,
          a.rating != null && b.rating != null && b.rating! > a.rating!,
        ],
      ),
      (
        label: context.l10n.numberOfBranches,
        values: [
          for (final d in details)
            context.l10n.branches3(
              (formatNumber(
                d.requireValue.branches,
                context.l10n.localeName,
              )).toString(),
              d.requireValue.branches,
            ),
        ],
        highlights: [
          details[0].requireValue.branches > details[1].requireValue.branches,
          details[1].requireValue.branches > details[0].requireValue.branches,
        ],
      ),
      (
        label: context.l10n.openHours,
        values: [
          for (final p in places)
            allDay(p) == null
                ? context.l10n.unavailable
                : allDay(p)!
                ? context.l10n.available
                : context.l10n.unavailable2,
        ],
        highlights: [
          allDay(a) == true && allDay(b) == false,
          allDay(b) == true && allDay(a) == false,
        ],
      ),
      for (final entry in [
        (context.l10n.pool2, context.l10n.pool),
        (context.l10n.sauna2, context.l10n.sauna),
        (context.l10n.personalTrainer, context.l10n.trainer),
      ])
        (
          label: entry.$1,
          values: [
            for (final p in places)
              amenity(p, entry.$2)
                  ? context.l10n.available
                  : context.l10n.unavailable2,
          ],
          highlights: [
            amenity(a, entry.$2) && !amenity(b, entry.$2),
            amenity(b, entry.$2) && !amenity(a, entry.$2),
          ],
        ),
    ];
    return ListView(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.twoClubsTheRightChoiceForYou,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: onChange,
              child: Text(
                context.l10n.changePlaces,
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          spacing: 10,
          children: [
            for (var i = 0; i < 2; i++)
              Expanded(child: _CompareHeader(places[i], slot: i)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                comparisonSummary(a, b, context.l10n),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                a.rating != null && b.rating != null && a.rating != b.rating
                    ? context.l10n.isRatedHigherCompareFacilitiesAndChoose(
                        (a.rating! > b.rating! ? a.name : b.name).toString(),
                      )
                    : context.l10n.comparePricesFacilitiesAndRatingsToFind,
                style: const TextStyle(fontSize: 12, color: AppColors.brand),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          context.l10n.detailedComparison,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              Container(
                color: AppColors.soft,
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    for (final p in places)
                      Expanded(
                        child: Text(
                          p.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brand,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    children: [
                      Text(
                        row.label,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        spacing: 12,
                        children: [
                          for (var i = 0; i < 2; i++)
                            Expanded(
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 34,
                                ),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: row.highlights[i]
                                      ? AppColors.soft
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Text(
                                  row.values[i],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brand,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: AppColors.line),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          spacing: 10,
          children: [
            for (final p in places)
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () =>
                      context.push('/places/${Uri.encodeComponent(p.id)}'),
                  child: Text(
                    context.l10n.view((p.name).toString()),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          context.l10n.greenHighlightsTheAdvantageForEachCriterion,
          style: TextStyle(fontSize: 11, color: AppColors.muted),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _CompareHeader extends StatelessWidget {
  const _CompareHeader(this.place, {required this.slot});
  final Venue place;
  final int slot;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 184,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PlaceImage(place.image),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .4, 1],
                colors: [
                  Color(0x0F050D0A),
                  Color(0x26050D0A),
                  Color(0xF5050D0A),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            top: 3,
            end: 3,
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: .9),
                minimumSize: const Size(48, 25),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: () => _replace(context, slot),
              child: Text(
                context.l10n.change,
                semanticsLabel: context.l10n.change2((place.name).toString()),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 14,
            start: 12,
            child: Text(
              place.rating == null
                  ? '—'
                  : formatNumber(place.rating!, context.l10n.localeName),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 14,
            start: 14,
            end: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [place.district, place.city]
                      .where((s) => s.isNotEmpty)
                      .join(context.l10n.formattedValue),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xCCFFFFFF),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
