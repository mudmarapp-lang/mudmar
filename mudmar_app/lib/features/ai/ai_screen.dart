import '../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../auth/auth_sheet.dart';
import '../compare/compare_controller.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/discovery_controller.dart';
import '../discovery/presentation/place_time_booking.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/venue_card.dart';
import 'ai_assistant.dart';

class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});
  @override
  ConsumerState<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final messages = <({bool user, String text})>[];
  Map<String, dynamic> preferences = {};
  final venues = <Venue>[];
  VenueQuery? query;
  int? nextPage;
  bool busy = false, paging = false;
  String? error, pageError, retryMessage;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    scroll.addListener(onScroll);
  }

  void onScroll() {
    if (scroll.position.userScrollDirection == ScrollDirection.idle) return;
    if (scroll.position.extentAfter < 250 &&
        nextPage != null &&
        !busy &&
        !paging &&
        pageError == null) {
      more();
    }
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void revealLatest({bool whileBusy = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (whileBusy && !busy) return;
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> send(String text, {bool retry = false}) async {
    text = text.trim();
    if (busy || text.isEmpty) return;
    if (text.length > 2000) return;
    await requireAuth(context, () async {
      if (!mounted || busy) return;
      final request = ++generation;
      setState(() {
        busy = true;
        error = null;
        retryMessage = text;
        if (!retry) messages.add((user: true, text: text));
        venues.clear();
        query = null;
        nextPage = null;
        pageError = null;
        paging = false;
        input.clear();
      });
      revealLatest(whileBusy: true);
      try {
        final reply = await ref
            .read(aiAssistantProvider)
            .send(text, preferences);
        if (!mounted || request != generation) return;
        setState(() {
          preferences = reply.preferences;
          messages.add((user: false, text: reply.text));
          if (reply.ready) {
            final origin = ref.read(locationPointProvider);
            if (preferences['use_location'] == true && origin == null) {
              messages.add((
                user: false,
                text: context.l10n.setYourLocationUsingChangeLocationSo,
              ));
            } else {
              query = reply.query(origin);
              nextPage = 1;
            }
          }
          busy = false;
          retryMessage = null;
        });
        if (reply.ready) await more();
        if (!reply.ready) revealLatest();
      } catch (e) {
        if (mounted && request == generation) {
          setState(() {
            busy = false;
            error = '$e';
          });
          revealLatest();
        }
      }
    });
  }

  Future<void> more() async {
    if (paging || nextPage == null || query == null) return;
    final request = generation, page = nextPage!, search = query!;
    setState(() {
      paging = true;
      pageError = null;
    });
    try {
      final result = await ref
          .read(venueRepositoryProvider)
          .searchPage(search, page: page, perPage: 5);
      if (!mounted || generation != request) return;
      setState(() {
        final ids = venues.map((v) => v.id).toSet();
        venues.addAll(result.items.where((v) => ids.add(v.id)));
        nextPage = result.nextPage;
        paging = false;
      });
    } catch (_) {
      if (mounted && generation == request) {
        setState(() {
          paging = false;
          pageError = context.l10n.unableToLoadPlaces2;
        });
      }
    }
  }

  Future<void> location() async {
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (_) => const _LocationSheet(),
    );
    if (!mounted || value == null) return;
    if (value == '__current') {
      await ref.read(locationProvider.notifier).locate();
      if (!mounted) return;
      if (ref.read(locationPointProvider) == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.unableToFindYourLocationEnterA)),
        );
        return;
      }
      await send(context.l10n.changeTheLocationToMyCurrentLocation);
    } else {
      await send(context.l10n.changeTheSearchLocationTo((value).toString()));
    }
  }

  Future<void> book(Venue venue) async {
    if (venue.bookingType == 'packages') {
      context.push('/places/${venue.id}/packages', extra: venue);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (_) => FractionallySizedBox(
        heightFactor: .9,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(venue.name, style: Theme.of(context).textTheme.titleLarge),
              Text(context.l10n.chooseADateAndTimePriceAnd),
              if (preferences['time'] != null)
                Text(
                  context.l10n.requestedTimeRiyadhTime(
                    (preferences['time']).toString(),
                  ),
                ),
              PlaceTimeBooking(
                place: venue,
                initialDate: DateTime.tryParse('${preferences['date']}'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget bubble(bool user, String text) => Align(
    alignment: user
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.centerEnd,
    child: FractionallySizedBox(
      widthFactor: user ? .84 : .93,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: user ? AppColors.brand : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: user ? null : Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (!user)
              Row(
                children: [
                  DesignAsset('ai_imgSparkles', size: 18),
                  SizedBox(width: 8),
                  Text(
                    context.l10n.mudmarAssistant,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: user ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget reply(String label, VoidCallback tap) => OutlinedButton(
    onPressed: busy || paging ? null : tap,
    style: OutlinedButton.styleFrom(
      alignment: AlignmentDirectional.centerStart,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.line),
      minimumSize: const Size(double.infinity, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: PageHeading(
                  context.l10n.mudmarAssistant,
                  subtitle: context.l10n.tellMeWhatMattersToYouAnd,
                ),
              ),
              IconButton(
                tooltip: context.l10n.newConversation,
                onPressed: busy || paging
                    ? null
                    : () {
                        setState(() {
                          ++generation;
                          input.clear();
                          messages.clear();
                          venues.clear();
                          preferences = {};
                          query = null;
                          nextPage = null;
                          error = null;
                          pageError = null;
                          retryMessage = null;
                        });
                      },
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              children: [
                if (messages.isEmpty) ...[
                  Text(
                    context.l10n.letSFindYourIdealPlace,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  bubble(false, context.l10n.hiTellMeAboutThePlaceYou),
                  const SizedBox(height: 14),
                  Text(
                    context.l10n.youCouldStartWith,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  for (final starter in [
                    context.l10n.aGymInAlYasminForAround,
                    context.l10n.aPoolAndSaunaAreMyTop,
                    context.l10n.iDLikeToBookACourt,
                  ]) ...[
                    reply(starter, () => send(starter)),
                    const SizedBox(height: 14),
                  ],
                  Text(
                    context.l10n.orDescribeWhatYouReLookingFor,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
                for (final message in messages) ...[
                  bubble(message.user, message.text),
                  const SizedBox(height: 14),
                ],
                if (busy || paging)
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text(context.l10n.searchingAndCheckingOptions),
                      ],
                    ),
                  ),
                if (error != null) ...[
                  Text(
                    error!,
                    semanticsLabel: context.l10n.unableToSendRequest(
                      (error).toString(),
                    ),
                  ),
                  reply(
                    context.l10n.tryAgain,
                    () => send(retryMessage!, retry: true),
                  ),
                  TextButton(
                    onPressed: () => context.push('/search'),
                    child: Text(context.l10n.directSearch),
                  ),
                ],
                if (query != null &&
                    !paging &&
                    pageError == null &&
                    venues.isEmpty) ...[
                  bubble(
                    false,
                    context.l10n.noMatchesForYourCurrentRequirementsTry,
                  ),
                  const SizedBox(height: 14),
                  reply(
                    context.l10n.allPlaces,
                    () => send(context.l10n.clearAllFiltersAndShowEveryPlace),
                  ),
                ],
                if (query != null) ...[
                  Text(
                    context
                        .l10n
                        .resultsMatchYourPreferencesFinalAvailabilityAnd,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  for (final venue in venues) ...[
                    VenueCard(venue),
                    const SizedBox(height: 8),
                    reply(
                      venue.bookingType == 'packages'
                          ? context.l10n.viewPackages
                          : context.l10n.chooseDateAndTime2,
                      () => book(venue),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
                if (pageError != null) ...[
                  Text(pageError!),
                  reply(context.l10n.reloadPlaces, more),
                ],
                if (nextPage != null && !paging && pageError == null)
                  Text(
                    context.l10n.scrollToSeeMore,
                    textAlign: TextAlign.center,
                  ),
                if (venues.length >= 2)
                  reply(context.l10n.compareThemForMe, () {
                    ref
                        .read(comparisonProvider.notifier)
                        .replace(venues.take(2).toList());
                    context.push('/compare');
                  }),
                if (messages.isNotEmpty && !busy) ...[
                  const SizedBox(height: 10),
                  reply(
                    context.l10n.aLittleCheaper,
                    () => send(context.l10n.iDLikeCheaperOptionsWhileKeeping),
                  ),
                  const SizedBox(height: 10),
                  reply(context.l10n.changeLocation2, location),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      textInputAction: TextInputAction.send,
                      onSubmitted: send,
                      decoration: InputDecoration(
                        hintText: context.l10n.describeWhatYouHaveInMind,
                        counterText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: context.l10n.sendMessage,
                    onPressed: busy ? null : () => send(input.text),
                    icon: const DesignAsset('ai_imgChatSend', size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LocationSheet extends StatefulWidget {
  const _LocationSheet();
  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  final text = TextEditingController();
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(
            context.l10n.whereDoYouPreferToTrain,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          TextField(
            controller: text,
            maxLength: 100,
            decoration: InputDecoration(
              hintText: context.l10n.searchForACityOrNeighbourhood,
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) Navigator.pop(context, v.trim());
            },
          ),
          FilledButton(
            onPressed: () {
              if (text.text.trim().isNotEmpty) {
                Navigator.pop(context, text.text.trim());
              }
            },
            child: Text(context.l10n.searchThisLocation),
          ),
          InformationRow(
            title: context.l10n.useMyCurrentLocation,
            detail: context.l10n.sportsVenuesNearYouWithinYourChosen,
            onTap: () => Navigator.pop(context, '__current'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
        ],
      ),
    ),
  );
}
