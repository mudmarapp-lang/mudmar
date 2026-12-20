import '../../core/network/maps_config.dart';
import 'ai_result_map.dart';
import 'ai_workspace.dart';
import '../profile/profile_controller.dart';
import '../memberships/slot_checkout_screen.dart';
import '../../l10n/localization.dart';
import '../../core/location/location_service.dart';
import '../auth/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../auth/auth_sheet.dart';
import '../favorites/favorite_controller.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/discovery_controller.dart';
import '../discovery/presentation/place_time_booking.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';

import 'ai_assistant.dart';
import 'ai_feedback.dart';
import 'ai_location_sheet.dart';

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
  int resultsRevision = 0;
  final animatedReplies = <int>{};
  final selected = <String, Venue>{};
  String? owner;
  String thread = newThread();
  String? preview, watch;
  Map<String, dynamic> alternatives = {};
  Future<void> saving = Future.value();
  bool saveFailed = false;
  bool previousResults = false;
  GeoPoint? searchOrigin;
  String? resolvedLocationRequest;
  AiConfirmedLocation? confirmedLocation;
  AiPendingQuestion? pendingQuestion;
  String? pendingLocationMessage, pendingLocationQuery;
  int? resultTotal;
  String? resultLocationLabel;
  Map<String, dynamic> resultFilters = {};
  Map<String, dynamic> normalized(Map<String, dynamic> values) => {
    'search': null,
    'category': null,
    'amenities': <String>[],
    'max_price': null,
    'slot_budget': null,
    'duration_minutes': null,
    'duration_days': null,
    'section': null,
    'sort': 'rating',
    'location': null,
    'booking_type': null,
    'date': null,
    'time': null,
    ...values,
    if (values['booking_type'] == 'slots') ...{
      'date': values['date'] ?? riyadhToday(),
      'duration_minutes': values['duration_minutes'] ?? 60,
      'max_price': null,
      'duration_days': null,
    } else ...{
      'slot_budget': null,
      'duration_minutes': null,
    },
    'radius_km': aiSearchRadius(values),
    'use_location': true,
  };
  String tr(String ar, String en) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  Future<void> searchPreferences(Map<String, dynamic> updated) async {
    if (busy || paging) return;
    final request = ++generation;
    setState(() {
      retryMessage = null;
      preferences = normalized(updated);
      pendingQuestion = null;
      busy = true;
      query = null;
      nextPage = null;
      pageError = null;
      error = null;
      previousResults = venues.isNotEmpty;
    });
    final ready = await prepareQuery(request);
    if (!mounted || request != generation) return;
    setState(() => busy = false);
    if (ready) await more();
    if (mounted && request == generation) saveChat();
  }

  Future<bool> prepareQuery(int request) async {
    final requested = (preferences['location'] as String? ?? '').trim();
    if (requested.isNotEmpty &&
        !(confirmedLocation?.matches(requested) ?? false)) {
      pendingLocationQuery = requested;
      final chosen = await location(initialQuery: requested, preparing: true);
      if (!mounted || request != generation) return false;
      if (!chosen) {
        setState(() {
          query = null;
          nextPage = null;
          messages.add((
            user: false,
            text: tr(
              'اختر الموقع المطلوب عشان أبحث حوله ضمن ١٥ كم.',
              'Choose the requested location so I can search within 15 km of it.',
            ),
          ));
        });
        return false;
      }
    } else if (searchOrigin == null ||
        (requested.isEmpty && resolvedLocationRequest != null)) {
      final current = ref.read(locationProvider);
      final mustLocate =
          current.point == null ||
          resolvedLocationRequest != null ||
          ref.read(locationCacheProvider).isSelected ||
          !ref.read(locationCacheProvider).isFresh;
      if (mustLocate) await ref.read(locationProvider.notifier).locate();
      if (!mounted || request != generation) return false;
      final located = ref.read(locationProvider);
      if (located.point == null || (mustLocate && located.failure != null)) {
        setState(() {
          query = null;
          nextPage = null;
          messages.add((
            user: false,
            text: context.l10n.setYourLocationUsingChangeLocationSo,
          ));
        });
        return false;
      }
      searchOrigin = located.point;
      resolvedLocationRequest = null;
      confirmedLocation = AiConfirmedLocation(
        id: 'current',
        label: located.address?.areaLabel.isNotEmpty == true
            ? located.address!.areaLabel
            : tr('موقعي الحالي', 'Current location'),
        point: searchOrigin!,
        source: 'gps',
      );
    }
    if (!mounted || request != generation || searchOrigin == null) return false;
    setState(() {
      query = AiReply('', true, preferences).query(searchOrigin);
      nextPage = 1;
    });
    return true;
  }

  @override
  void initState() {
    super.initState();

    owner = ref.read(authProvider).value?.token;
  }

  void saveChat() {
    if (messages.isEmpty || owner == null) return;
    final token = owner, id = thread;
    final data = {
      'history': messages
          .skip(maxHistoryOffset())
          .map(
            (m) => {'role': m.user ? 'user' : 'assistant', 'content': m.text},
          )
          .toList(),
      'preferences': Map.of(preferences),
      'pending_question': pendingQuestion?.toJson(),
    };
    saving = saving.then((_) async {
      if (!mounted || owner != token) return;
      try {
        await ref
            .read(profileApiProvider)
            .request('ai/chats/$id', method: 'PUT', body: data);
        if (mounted && thread == id && saveFailed) {
          setState(() => saveFailed = false);
        }
      } catch (_) {
        if (mounted && thread == id) setState(() => saveFailed = true);
      }
    });
  }

  int maxHistoryOffset() => messages.length > 100 ? messages.length - 100 : 0;

  Future<void> openPanel(AiPanel panel, {int minutes = 60}) async {
    final token = owner;
    if (panel == AiPanel.chats) await saving;
    if (!mounted || owner != token) return;
    final snapshot = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      builder: (_) => AiWorkspace(
        panel: panel,
        minutes: minutes,
        onDeleted: (id) {
          if (mounted && thread == id) clearConversation();
        },
      ),
    );
    if (snapshot == null || !mounted || owner != token) return;
    clearConversation();
    setState(() {
      thread = snapshot['thread'];
      for (final turn in snapshot['history']) {
        messages.add((user: turn['role'] == 'user', text: turn['content']));
      }
      final saved = snapshot['preferences'] is Map
          ? Map<String, dynamic>.from(snapshot['preferences'])
          : <String, dynamic>{};
      if (saved.isNotEmpty) {
        if (saved['date'] != null &&
            (saved['date'] as String).compareTo(riyadhToday()) < 0) {
          saved['date'] = null;
          saved['time'] = null;
        }
        preferences = normalized(saved);
      }
      final question = snapshot['pending_question'];
      if (question != null) {
        pendingQuestion = AiPendingQuestion(
          question['field'],
          question['text'],
        );
      }
    });
    revealLatest();
  }

  Future<void> subscribe() async {
    final key = watch;
    if (key == null ||
        !await confirmAi(
          context,
          tr('تنبيه عند التوفر', 'Availability alert'),
          tr(
            'نحفظ شروط البحث والموقع حتى موعدك ونرسل إشعارًا واحدًا إذا توفر ملعب. لن يتم الحجز تلقائيًا.',
            'Save this search and location until the requested time and notify me once if a court opens. No automatic booking.',
          ),
          tr('فعّل التنبيه', 'Enable alert'),
        ) ||
        !mounted ||
        key != watch) {
      return;
    }
    try {
      await ref
          .read(profileApiProvider)
          .request('ai/alerts', method: 'POST', body: {'watch': key});
      if (mounted && key == watch) {
        setState(() {
          watch = null;
          addAssistant(tr('تم تفعيل التنبيه', 'Availability alert enabled'));
        });
        saveChat();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AuthFailure ? e.message : context.l10n.unableToLoadData,
            ),
          ),
        );
      }
    }
  }

  void clearConversation() {
    ++generation;
    setState(() {
      thread = newThread();
      saveFailed = false;
      preview = null;
      watch = null;
      alternatives = {};
      animatedReplies.clear();
      messages.clear();
      preferences = {};
      venues.clear();
      selected.clear();
      input.clear();
      query = null;
      nextPage = null;
      busy = false;
      paging = false;
      error = null;
      pageError = null;
      retryMessage = null;
      previousResults = false;
      searchOrigin = null;
      resolvedLocationRequest = null;
      confirmedLocation = null;
      pendingQuestion = null;
      pendingLocationMessage = null;
      pendingLocationQuery = null;
      resultTotal = null;
      resultLocationLabel = null;
      resultFilters = {};
      ++resultsRevision;
    });
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void revealLatest({bool whileBusy = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (whileBusy && !busy && !paging) return;
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void addAssistant(String text) {
    animatedReplies.add(messages.length);
    messages.add((user: false, text: text));
  }

  AiRequestContext requestContext(String currentMessage) {
    final current = messages.lastIndexWhere(
      (m) => m.user && m.text == currentMessage,
    );
    final history = (current < 0 ? messages : messages.take(current))
        .map((m) => {'role': m.user ? 'user' : 'assistant', 'content': m.text})
        .toList();
    final request = generation;
    return AiRequestContext(
      onPreview: (value) {
        if (!mounted || generation != request || !busy) return;
        setState(() => preview = value);
        if (scroll.hasClients && scroll.position.extentAfter < 90) {
          revealLatest(whileBusy: true);
        }
      },
      history: history,
      pendingQuestion: pendingQuestion,
      location: confirmedLocation,
      places: List.of(venues.take(10)),
      total: resultTotal,
      filters: Map.of(resultFilters),
    );
  }

  Future<void> send(
    String text, {
    bool retry = false,
    bool locationConfirmed = false,
  }) async {
    text = text.trim();
    if (busy || paging || text.isEmpty || text.length > 2000) return;
    await requireAuth(context, () async {
      if (!mounted || busy) return;
      if (!retry && pendingLocationQuery != null) {
        preferences = normalized(
          Map.of(preferences)
            ..['location'] = confirmedLocation?.source == 'google'
                ? confirmedLocation?.label
                : null,
        );
        pendingLocationMessage = null;
        pendingLocationQuery = null;
      }
      final local = aiLocalRefinement(
        text,
        preferences,
        pendingQuestion: pendingQuestion,
        amenityNames: {
          for (final slug in preferences['amenities'] as List? ?? [])
            '$slug': amenityLabel('$slug'),
        },
      );
      if (local != null && pendingLocationQuery == null) {
        setState(() {
          if (!retry) messages.add((user: true, text: text));
          input.clear();
          addAssistant(
            tr(
              'أحدّث الخيارات مع الحفاظ على باقي تفضيلاتك.',
              'Updating the options while keeping your other preferences.',
            ),
          );
        });
        await searchPreferences(local);
        return;
      }
      final request = ++generation;
      setState(() {
        busy = true;
        error = null;
        retryMessage = text;
        animatedReplies.clear();
        if (!retry) messages.add((user: true, text: text));
        pageError = null;
        previousResults = venues.isNotEmpty;
        input.clear();
      });
      revealLatest(whileBusy: true);
      try {
        final namedLocation = locationConfirmed
            ? null
            : requestedAiLocation(text) ??
                  (pendingQuestion?.field == 'location' && text.length <= 100
                      ? text
                      : null);
        final knownArea = ref.read(locationProvider).address;
        final alreadyHere =
            namedLocation != null &&
            ((confirmedLocation?.matches(namedLocation) ?? false) ||
                namedLocation == knownArea?.neighborhood);
        if (alreadyHere && searchOrigin == null) {
          searchOrigin = ref.read(locationPointProvider);
          resolvedLocationRequest = namedLocation;
          if (searchOrigin != null) {
            confirmedLocation = AiConfirmedLocation(
              id: 'current',
              label: namedLocation,
              point: searchOrigin!,
              source: 'gps',
              aliases: [namedLocation],
            );
          }
        }
        if (namedLocation != null && !alreadyHere) {
          pendingLocationMessage = text;
          pendingLocationQuery = namedLocation;
          final confirmed = await location(
            initialQuery: namedLocation,
            preparing: true,
          );
          if (!mounted || request != generation) return;
          if (!confirmed) {
            setState(() {
              busy = false;
              retryMessage = null;
              query = null;
              nextPage = null;
              addAssistant(
                tr(
                  'طلبك محفوظ هنا. أكّد الموقع عشان أكمل البحث بنفس التفضيلات.',
                  'Your request is waiting here. Confirm the location to continue with the same preferences.',
                ),
              );
            });
            return;
          }
        }
        final contextSnapshot = requestContext(text);
        final reply = await ref
            .read(aiAssistantProvider)
            .send(text, preferences, context: contextSnapshot)
            .timeout(const Duration(seconds: 45));
        if (!mounted || request != generation) return;
        final action = reply.nextAction == AiAction.availabilityAlert
            ? AiAction.searchPlaces
            : reply.nextAction;
        setState(() {
          pendingQuestion = action == AiAction.askQuestion
              ? AiPendingQuestion(reply.questionField, reply.text)
              : null;
          if ([
            AiAction.askQuestion,
            AiAction.searchPlaces,
            AiAction.confirmLocation,
          ].contains(action)) {
            preferences = normalized({
              ...reply.preferences,
              if ((namedLocation != null ||
                      locationConfirmed ||
                      (reply.locationMode == 'keep' &&
                          action != AiAction.confirmLocation)) &&
                  confirmedLocation != null)
                'location': confirmedLocation!.source == 'google'
                    ? confirmedLocation!.label
                    : null,
              if (reply.locationMode == 'current') 'location': null,
            });
          } else {
            previousResults = false;
          }
          addAssistant(reply.text);
          if (preview != null) animatedReplies.remove(messages.length - 1);
          preview = null;
          if (action == AiAction.askQuestion ||
              action == AiAction.confirmLocation) {
            query = null;
            nextPage = null;
          }
          retryMessage = null;
        });
        saveChat();
        final panel = switch (action) {
          AiAction.myBookings => AiPanel.bookings,
          AiAction.upcoming => AiPanel.upcoming,
          AiAction.reminder => AiPanel.reminder,
          AiAction.repeatBooking => AiPanel.repeat,
          AiAction.memberships => AiPanel.memberships,
          AiAction.cancelBooking => AiPanel.cancel,
          AiAction.reschedule => AiPanel.reschedule,
          _ => null,
        };
        if (panel != null) {
          setState(() => busy = false);
          await openPanel(panel, minutes: reply.reminderMinutes);
        } else if (action == AiAction.confirmLocation) {
          pendingLocationQuery = preferences['location'] as String?;
          final ready = await prepareQuery(request);
          if (!mounted || request != generation) return;
          setState(() => busy = false);
          if (ready) await more();
        } else if (action == AiAction.searchPlaces) {
          final ready = await prepareQuery(request);
          if (!mounted || request != generation) return;
          setState(() => busy = false);
          if (ready) await more();
        } else {
          setState(() => busy = false);
          if (action == AiAction.comparePlaces ||
              action == AiAction.selectPlace) {
            final ids = reply.placeIds;
            final available = {
              for (final venue in contextSnapshot.places) venue.id: venue,
            };
            final valid =
                ids.toSet().length == ids.length &&
                ids.every(available.containsKey);
            if (valid && action == AiAction.comparePlaces && ids.length == 2) {
              setState(() {
                selected.clear();
                for (final id in ids) {
                  selected[id] = available[id]!;
                }
              });
            } else if (valid &&
                action == AiAction.selectPlace &&
                ids.length == 1) {
              final venue = available[ids.single]!;
              if (reply.intent == 'book') {
                if (venue.quotes.length == 1) {
                  final quote = venue.quotes.single;
                  context.push(
                    '/slot-checkout',
                    extra: SlotCheckout(venue, quote.resource, quote.slot),
                  );
                } else {
                  await book(venue);
                }
              } else {
                context.push('/places/${venue.id}');
              }
            } else {
              setState(
                () => addAssistant(
                  tr(
                    'حدّد الأماكن من البطاقات المعروضة عشان أقدر أختارها لك.',
                    'Choose from the displayed cards so I can identify the places.',
                  ),
                ),
              );
            }
          }
          revealLatest();
        }
      } catch (_) {
        if (mounted && request == generation) {
          setState(() {
            busy = false;
            preview = null;
            error = tr(
              'تعذّر الوصول للمساعد. جرّب مرة ثانية، أو استخدم البحث المباشر.',
              'Could not reach the assistant. Try again or use direct search.',
            );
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
          .searchPage(search, page: page, perPage: 5)
          .timeout(const Duration(seconds: 30));
      if (!mounted || generation != request) return;
      setState(() {
        if (page == 1) {
          ++resultsRevision;
          resultTotal = result.total;
          alternatives = result.alternatives;
          watch = result.watch;
          resultLocationLabel = confirmedLocation?.label;
          resultFilters = Map.of(preferences);
          venues.clear();
          selected.clear();
          previousResults = false;
        }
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

  Future<bool> location({
    String initialQuery = '',
    bool preparing = false,
  }) async {
    final request = generation;
    final value = await showModalBottomSheet<AiLocationChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (_) => AiLocationSheet(
        initialQuery: initialQuery.isEmpty
            ? pendingLocationQuery ?? ''
            : initialQuery,
      ),
    );
    if (!mounted ||
        value == null ||
        request != generation ||
        (!preparing && (busy || paging))) {
      return false;
    }
    String? label;
    if (value.place case final place?) {
      ref.read(locationProvider.notifier).selectLocation(place);
      searchOrigin = place.point;
      label = place.address.label.characters.take(100).join();
      resolvedLocationRequest = label;
      confirmedLocation = AiConfirmedLocation(
        id: value.placeId!,
        label: label,
        point: place.point,
        source: 'google',
        aliases: [
          if (initialQuery.isNotEmpty) initialQuery,
          ?pendingLocationQuery,
          if (value.name != null) value.name!,
        ],
      );
    } else {
      await ref.read(locationProvider.notifier).locate();
      if (!mounted || request != generation) return false;
      final location = ref.read(locationProvider);
      if (location.point == null || location.failure != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.unableToFindYourLocationEnterA)),
        );
        return false;
      }
      searchOrigin = location.point;
      resolvedLocationRequest = null;
      confirmedLocation = AiConfirmedLocation(
        id: 'current',
        label: location.address?.areaLabel.isNotEmpty == true
            ? location.address!.areaLabel
            : tr('موقعي الحالي', 'Current location'),
        point: searchOrigin!,
        source: 'gps',
      );
    }
    setState(() {
      // Cards from a previous center must not remain under the newly selected location.
      venues.clear();
      selected.clear();
      resultTotal = null;
      resultLocationLabel = null;
      resultFilters = {};
      query = null;
      nextPage = null;
      preferences = normalized(Map.of(preferences)..['location'] = label);
      messages.add((
        user: true,
        text: label == null || label.isEmpty
            ? context.l10n.changeTheLocationToMyCurrentLocation
            : context.l10n.changeTheSearchLocationTo(label),
      ));
    });
    final resumeMessage = pendingLocationMessage;
    pendingLocationMessage = null;
    pendingLocationQuery = null;
    if (!preparing) {
      if (resumeMessage != null) {
        await send(resumeMessage, retry: true, locationConfirmed: true);
      } else {
        await searchPreferences(Map.of(preferences));
      }
    }
    return true;
  }

  Future<void> book(Venue venue) async {
    if (venue.bookingType == 'packages' ||
        (venue.bookingType == 'both' &&
            preferences['booking_type'] == 'packages')) {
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

  Future<void> editPreference(String key, String label) async {
    final controller = TextEditingController(text: '${preferences[key] ?? ''}');
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: ['slot_budget', 'max_price', 'radius_km'].contains(key)
              ? TextInputType.number
              : TextInputType.text,
          decoration: InputDecoration(hintText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim().replaceAllMapped(
                RegExp('[٠-٩]'),
                (m) => '٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!).toString(),
              );
              if ((['slot_budget', 'max_price', 'radius_km'].contains(key)) &&
                  (int.tryParse(text) == null ||
                      int.parse(text) < 1 ||
                      int.parse(text) >
                          (key == 'radius_km' ? aiMaxRadiusKm : 1000000))) {
                return;
              }
              Navigator.pop(ctx, text);
            },
            child: Text(tr('تطبيق', 'Apply')),
          ),
        ],
      ),
    );
    // The dialog route may still be animating out and using its controller.
    Future<void>.delayed(const Duration(seconds: 1), controller.dispose);
    if (!mounted || value == null) return;
    final updated = Map<String, dynamic>.of(preferences);
    updated[key] = ['slot_budget', 'max_price', 'radius_km'].contains(key)
        ? int.parse(value)
        : value;

    await searchPreferences(updated);
  }

  String preferenceValue(String key) {
    final value = preferences[key];
    if (key == 'section') {
      return switch (value) {
        'men' => tr('رجال', 'Men'),
        'women' => tr('نساء', 'Women'),
        _ => tr('رجال ونساء', 'Men and women'),
      };
    }
    if (key == 'booking_type') {
      return value == 'packages'
          ? tr('اشتراك', 'Membership')
          : tr('حجز بالوقت', 'Timed booking');
    }
    if (key == 'max_price' || key == 'slot_budget') {
      return '${formatNumber(value as num, context.l10n.localeName)} ${tr('ريال', 'SAR')}';
    }
    if (value is num) return formatNumber(value, context.l10n.localeName);
    return '$value';
  }

  String amenityLabel(String slug) =>
      ref
          .read(amenitiesProvider)
          .value
          ?.where((a) => a.slug == slug)
          .firstOrNull
          ?.name ??
      switch (slug) {
        'pool' => tr('مسبح', 'Pool'),
        'sauna' => tr('ساونا', 'Sauna'),
        _ => slug,
      };

  Future<void> choosePreference(String key, String label) async {
    if (['slot_budget', 'max_price', 'radius_km'].contains(key)) {
      await editPreference(key, label);
      return;
    }
    if (key == 'date') {
      final now = DateTime.now().toUtc().add(const Duration(hours: 3));
      final today = DateTime(now.year, now.month, now.day);
      final date = await showDatePicker(
        context: context,
        firstDate: today,
        lastDate: today.add(const Duration(days: 90)),
        initialDate: today,
      );
      if (!mounted || date == null) return;
      await searchPreferences(
        Map.of(preferences)
          ..['date'] =
              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      );
      return;
    }
    if (key == 'time') {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (!mounted || time == null) return;
      await searchPreferences(
        Map.of(preferences)
          ..['time'] =
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      );
      return;
    }
    final options = <String, String>{
      if (key == 'section') ...{
        'men': tr('رجال', 'Men'),
        'women': tr('نساء', 'Women'),
        'both': tr('رجال ونساء', 'Men and women'),
      },
      if (key == 'booking_type') ...{
        'packages': tr('اشتراك', 'Membership'),
        'slots': tr('حجز بالوقت', 'Timed booking'),
      },
      if (key == 'duration_minutes')
        for (final minutes in [30, 45, 60, 90, 120, 180])
          '$minutes': context.l10n.minutes(
            formatNumber(minutes, context.l10n.localeName),
            minutes,
          ),
      if (key == 'duration_days')
        for (final days in [1, 7, 30, 90, 365])
          '$days':
              '${formatNumber(days, context.l10n.localeName)} ${tr('يوم', 'days')}',
      if (key == 'category')
        for (final category
            in ref.read(categoriesProvider).value ?? <VenueCategory>[])
          category.name: category.name,
    };
    if (options.isEmpty) {
      await send(
        tr(
          'أريد تغيير $label، اسألني عن القيمة الجديدة',
          'I want to change $label. Ask me for the new value.',
        ),
      );
      return;
    }
    final value = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final option in options.entries)
              ListTile(
                title: Text(option.value),
                onTap: () => Navigator.pop(ctx, option.key),
              ),
          ],
        ),
      ),
    );
    if (!mounted || value == null) return;
    final updated = Map<String, dynamic>.of(preferences)
      ..[key] = key == 'duration_days' || key == 'duration_minutes'
          ? int.parse(value)
          : value;
    if (key == 'booking_type' && value == 'packages') {
      updated['date'] = null;
      updated['time'] = null;
      if (updated['sort'] == 'earliest') updated['sort'] = 'best';
    }
    if (key == 'booking_type' && value == 'slots') {
      updated['max_price'] = null;
      updated['duration_days'] = null;
    }
    await searchPreferences(updated);
  }

  Widget preferenceChips() {
    final labels = <String, String>{
      'search': tr('البحث', 'Search'),
      'category': tr('النشاط', 'Activity'),
      'section': tr('القسم', 'Section'),
      'max_price': tr('الميزانية', 'Budget'),
      'slot_budget': tr('ميزانية الملعب', 'Court budget'),
      'duration_minutes': tr('المدة بالدقائق', 'Minutes'),
      'duration_days': tr('مدة الباقة بالأيام', 'Package days'),
      'date': tr('التاريخ', 'Date'),
      'time': tr('الوقت', 'Time'),
      'booking_type': tr('نوع الحجز', 'Booking type'),
      'radius_km': tr('المسافة كم', 'Radius km'),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('تفضيلاتك — اضغط للتعديل', 'Your preferences — tap to edit')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in labels.entries)
                if (preferences[entry.key] != null &&
                    '${preferences[entry.key]}'.isNotEmpty &&
                    (entry.key != 'radius_km' ||
                        preferences['use_location'] == true))
                  InputChip(
                    label: Text(
                      '${entry.value}: ${preferenceValue(entry.key)}',
                    ),
                    onPressed: busy || paging
                        ? null
                        : () {
                            if (entry.key == 'search') {
                              editPreference(entry.key, entry.value);
                            } else {
                              choosePreference(entry.key, entry.value);
                            }
                          },
                    onDeleted: busy || paging
                        ? null
                        : () => searchPreferences(
                            Map.of(preferences)
                              ..[entry.key] = entry.key == 'radius_km'
                                  ? aiMaxRadiusKm
                                  : null,
                          ),
                  ),
              for (final amenity in (preferences['amenities'] as List? ?? []))
                InputChip(
                  label: Text(amenityLabel('$amenity')),
                  onPressed: busy || paging
                      ? null
                      : () => send(
                          tr(
                            'أريد تغيير المرفق $amenity',
                            'I want to change amenity $amenity',
                          ),
                        ),
                  onDeleted: busy || paging
                      ? null
                      : () => searchPreferences(
                          Map.of(preferences)
                            ..['amenities'] = (preferences['amenities'] as List)
                                .where((a) => a != amenity)
                                .toList(),
                        ),
                ),
              if (preferences['use_location'] == true)
                InputChip(
                  label: Text(
                    resolvedLocationRequest ??
                        tr('موقعي الحالي', 'Current location'),
                  ),
                  onPressed: busy || paging ? null : location,
                  onDeleted: busy || paging
                      ? null
                      : () => searchPreferences(
                          Map.of(preferences)..['location'] = null,
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget contextualActions() {
    if (pendingLocationQuery != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          reply(
            tr('تأكيد الموقع وإكمال الطلب', 'Confirm location and resume'),
            () => location(initialQuery: pendingLocationQuery!),
          ),
          TextButton(
            onPressed: () => setState(() {
              pendingLocationMessage = null;
              pendingLocationQuery = null;
              preferences = normalized(
                Map.of(preferences)
                  ..['location'] = confirmedLocation?.source == 'google'
                      ? confirmedLocation?.label
                      : null,
              );
              addAssistant(
                tr(
                  'تم إلغاء الطلب المعلّق. وش تبي تبحث عنه؟',
                  'Pending request cancelled. What would you like to find?',
                ),
              );
            }),
            child: Text(tr('إلغاء الطلب', 'Cancel request')),
          ),
        ],
      );
    }
    if (pendingQuestion != null) {
      final options = switch (pendingQuestion!.field) {
        'category' => [
          tr('نادي رياضي', 'Gym'),
          tr('ملعب بادل', 'Padel court'),
          tr('مسبح', 'Pool'),
        ],
        'section' => [
          tr('رجال', 'Men'),
          tr('نساء', 'Women'),
          tr('رجال ونساء', 'Men and women'),
        ],
        'booking_type' => [
          tr('اشتراك', 'Membership'),
          tr('حجز ملعب', 'Court booking'),
        ],
        _ => <String>[],
      };
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in options)
            ActionChip(label: Text(option), onPressed: () => send(option)),
          if (pendingQuestion!.field == 'location')
            ActionChip(
              label: Text(context.l10n.changeLocation2),
              onPressed: location,
            ),
        ],
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (venues.isNotEmpty) ...[
          ActionChip(
            label: Text(tr('الأنسب لي', 'Best match')),
            onPressed: () =>
                searchPreferences({...preferences, 'sort': 'best'}),
          ),
          ActionChip(
            label: Text(tr('الأقرب', 'Nearest')),
            onPressed: () =>
                searchPreferences({...preferences, 'sort': 'distance'}),
          ),
          if (preferences['booking_type'] == 'slots') ...[
            ActionChip(
              label: Text(tr('أقرب موعد', 'Earliest')),
              onPressed: () =>
                  searchPreferences({...preferences, 'sort': 'earliest'}),
            ),
            ActionChip(
              label: Text(tr('ميزانية الملعب', 'Court budget')),
              onPressed: () =>
                  editPreference('slot_budget', tr('الميزانية', 'Budget')),
            ),
            ActionChip(
              label: Text(tr('وقت محدد', 'Exact time')),
              onPressed: () => choosePreference('time', ''),
            ),
          ],
          ActionChip(
            label: Text(context.l10n.aLittleCheaper),
            onPressed: () =>
                searchPreferences(Map.of(preferences)..['sort'] = 'price'),
          ),
          ActionChip(
            label: Text(tr('الأعلى تقييمًا', 'Highest rated')),
            onPressed: () =>
                searchPreferences(Map.of(preferences)..['sort'] = 'rating'),
          ),
          if (preferences['booking_type'] != 'slots')
            ActionChip(
              label: Text(tr('تغيير الميزانية', 'Change budget')),
              onPressed: () =>
                  editPreference('max_price', tr('الميزانية', 'Budget')),
            ),
        ],
        ActionChip(
          label: Text(context.l10n.changeLocation2),
          onPressed: location,
        ),
      ],
    );
  }

  String get noMatchSummary {
    final filters = resultFilters;
    final parts = <String>[
      '${tr('ضمن', 'Within')} ${formatNumber(aiSearchRadius(filters), context.l10n.localeName)} ${tr('كم من', 'km of')} ${resultLocationLabel ?? tr('الموقع المحدد', 'the selected location')}',
      if (filters['date'] != null)
        '${filters['date']} ${filters['time'] ?? ''}',
      if (filters['duration_minutes'] != null)
        context.l10n.minutes(
          '${filters['duration_minutes']}',
          filters['duration_minutes'],
        ),
      if (filters['slot_budget'] != null)
        context.l10n.sar2('${filters['slot_budget']}'),
      if (filters['category'] != null) '${filters['category']}',
      if (filters['max_price'] is num)
        '${tr('حتى', 'Up to')} ${formatNumber(filters['max_price'] as num, context.l10n.localeName)} ${tr('ريال', 'SAR')}${filters['duration_days'] == null ? '' : ' / ${filters['duration_days']} ${tr('يوم', 'days')}'}',
      if (filters['section'] != null)
        switch (filters['section']) {
          'men' => tr('رجال', 'Men'),
          'women' => tr('نساء', 'Women'),
          _ => tr('رجال ونساء', 'Men and women'),
        },
      for (final amenity in filters['amenities'] as List? ?? [])
        amenityLabel('$amenity'),
    ];
    return '${tr('ما لقينا أماكن تطابق هالشروط مع بعض:', 'No places matched these combined requirements:')} ${parts.join(' · ')}. ${tr('جرّب تعديل شرط واحد.', 'Try changing one requirement.')}';
  }

  Future<void> increaseBudget() async {
    if (busy || paging) return;
    final current = preferences['max_price'];
    if (current is! num || current <= 0 || current >= 1000000) return;
    final next = ((current.toInt() * 6 + 4) ~/ 5).clamp(0, 1000000);
    final amount = formatNumber(next, context.l10n.localeName);
    final previous = formatNumber(current, context.l10n.localeName);
    final updated = Map<String, dynamic>.of(preferences)..['max_price'] = next;
    FocusScope.of(context).unfocus();
    setState(() {
      input.clear();
      messages.add((
        user: true,
        text: tr(
          'زيادة الميزانية ٢٠٪ من $previous إلى $amount ريال',
          'Increase budget 20% from $previous to SAR $amount',
        ),
      ));
      addAssistant(
        tr(
          'أبحث الآن من جديد بميزانية حتى $amount ريال، مع الحفاظ على باقي الشروط.',
          'Searching again now with a budget up to SAR $amount, keeping the other requirements.',
        ),
      );
    });
    final search = searchPreferences(updated);
    revealLatest(whileBusy: true);
    await search;
    if (mounted) revealLatest();
  }

  Widget recoveryActions() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      if (watch != null)
        ActionChip(
          avatar: const Icon(Icons.notifications_active_outlined),
          label: Text(tr('نبّهني إذا توفر', 'Notify me when available')),
          onPressed: subscribe,
        ),
      for (final option in alternatives.entries)
        alternative(option.key, option.value),
      if (alternatives.isEmpty) ...[
        if (preferences['max_price'] is num &&
            (preferences['max_price'] as num) > 0 &&
            (preferences['max_price'] as num) < 1000000)
          ActionChip(
            label: Text(tr('زيادة الميزانية ٢٠٪', 'Increase budget 20%')),
            onPressed: busy || paging ? null : increaseBudget,
          ),
        if (preferences['use_location'] == true &&
            aiSearchRadius(preferences) < aiMaxRadiusKm)
          ActionChip(
            label: Text(tr('توسيع المسافة', 'Expand distance')),
            onPressed: () => searchPreferences(
              Map.of(preferences)
                ..['radius_km'] = (aiSearchRadius(preferences) * 2).clamp(
                  .1,
                  aiMaxRadiusKm,
                ),
            ),
          ),
        for (final amenity in preferences['amenities'] as List? ?? [])
          ActionChip(
            label: Text(
              tr(
                'بدون ${amenityLabel('$amenity')}',
                'Without ${amenityLabel('$amenity')}',
              ),
            ),
            onPressed: () => searchPreferences(
              Map.of(preferences)
                ..['amenities'] = (preferences['amenities'] as List)
                    .where((a) => a != amenity)
                    .toList(),
            ),
          ),
      ],
      ActionChip(
        label: Text(context.l10n.changeLocation2),
        onPressed: location,
      ),
    ],
  );

  Widget alternative(String key, Map<String, dynamic> option) {
    final value = option['value'];
    final label = switch (key) {
      'slot_time' => tr('أوقات أخرى', 'Other times'),
      'radius_km' => tr('ضمن ١٥ كم', 'Within 15 km'),
      'slot_budget' || 'max_price' => tr('حتى $value ريال', 'Up to SAR $value'),
      _ => tr('بدون ${amenityLabel(value)}', 'Without ${amenityLabel(value)}'),
    };
    return ActionChip(
      label: Text('$label · ${option['total']}'),
      onPressed: () {
        final updated = Map.of(preferences);
        if (key.startsWith('without_')) {
          updated['amenities'] = (preferences['amenities'] as List)
              .where((a) => a != value)
              .toList();
        } else {
          updated[key == 'slot_time' ? 'time' : key] = value;
        }
        searchPreferences(updated);
      },
    );
  }

  Widget inlineComparison() {
    final pair = selected.values.toList();
    final l = context.l10n;
    String cost(Venue v) => v.quotes.isEmpty
        ? v.priceLabel(l)
        : '${v.priceLabel(l)} · ${l.minutes('${v.quotes.first.resource.durations.first}', v.quotes.first.resource.durations.first)}';
    final rows = <List<String>>[
      [tr('المكان', 'Venue'), for (final v in pair) v.name],
      [tr('السعر', 'Price'), for (final v in pair) cost(v)],
      [
        tr('المسافة', 'Distance'),
        for (final v in pair)
          v.distance == null ? '—' : formatDistance(v.distance!, l),
      ],
      [
        tr('التقييم', 'Rating'),
        for (final v in pair) '${v.ratingLabel(l)} (${v.reviewCount})',
      ],
      if (pair.any((v) => v.quotes.isNotEmpty))
        [
          tr('الوقت', 'Time'),
          for (final v in pair)
            v.quotes.map((q) => q.slot.timeLabel(l)).join(' · '),
        ],
      [
        tr('المرافق', 'Amenities'),
        for (final v in pair) v.amenities.take(4).join(' · '),
      ],
    ];
    return Card(
      key: const ValueKey('ai-inline-comparison'),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {0: FractionColumnWidth(.25)},
        children: [
          for (final (i, row) in rows.indexed)
            TableRow(
              decoration: BoxDecoration(
                color: i == 0
                    ? AppColors.brand
                    : i.isOdd
                    ? Colors.white
                    : AppColors.soft,
              ),
              children: [
                for (final value in row)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      value,
                      style: TextStyle(
                        fontWeight: i == 0 ? FontWeight.bold : null,
                        color: i == 0 ? Colors.white : AppColors.ink,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget recommendations() => LayoutBuilder(
    builder: (context, constraints) {
      final cardWidth = constraints.maxWidth * .88;
      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth == 0 &&
              notification is ScrollUpdateNotification &&
              notification.dragDetails != null &&
              notification.metrics.extentAfter < cardWidth &&
              !busy &&
              !paging &&
              pageError == null &&
              nextPage != null) {
            more();
          }
          return false;
        },
        child: SingleChildScrollView(
          key: ValueKey('ai-recommendations-$resultsRevision'),
          primary: false,
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < venues.length; index++)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: index == venues.length - 1 ? 0 : 12,
                  ),
                  child: SizedBox(
                    width: cardWidth,
                    child: KeyedSubtree(
                      key: ValueKey('ai-venue-${venues[index].id}'),
                      child: recommendation(venues[index]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget recommendation(Venue venue) {
    final quotes = venue.quotes;
    final package =
        venue.bookingType == 'packages' ||
        (venue.bookingType == 'both' &&
            resultFilters['booking_type'] == 'packages');
    final reasons = <String>[
      if (quotes.isNotEmpty && resultFilters['slot_budget'] != null)
        tr('ضمن ميزانيتك', 'Within budget'),
      if (venue.price != null &&
          preferences['max_price'] is num &&
          venue.price! <= (preferences['max_price'] as num) &&
          preferences['duration_days'] != null &&
          '${preferences['duration_days']}' == venue.pricePeriod)
        tr('ضمن ميزانيتك', 'Within your budget'),
      if (venue.amenities.isNotEmpty) venue.amenities.take(3).join(' · '),
      if (venue.distance != null)
        context.l10n.distanceAway(
          formatDistance(venue.distance!, context.l10n),
        ),
    ];
    final checked = selected.containsKey(venue.id);
    final badge = previousResults || venues.first.id != venue.id
        ? null
        : switch (resultFilters['sort']) {
            'best' => tr('الأنسب لك', 'Best match'),
            'earliest' when quotes.isNotEmpty => tr(
              'أقرب موعد',
              'Earliest available',
            ),
            'price'
                when quotes.isNotEmpty ||
                    (venue.price != null &&
                        resultFilters['duration_days'] != null) =>
              tr('الأقل سعرًا', 'Lowest price'),
            'rating' when venue.rating != null => tr(
              'الأعلى تقييمًا',
              'Highest rated',
            ),
            'distance' when venue.distance != null => tr('الأقرب', 'Nearest'),
            _ => null,
          };
    final favorite = ref.watch(favoriteProvider(venue.id)).value ?? false;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => context.push('/places/${venue.id}'),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 82,
                            height: 86,
                            child: venue.image.startsWith('assets/')
                                ? Image.asset(
                                    venue.image,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, error, stack) =>
                                        const Icon(Icons.place_outlined),
                                  )
                                : Image.network(
                                    venue.image,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, error, stack) =>
                                        const Icon(Icons.place_outlined),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (badge != null)
                                Text(
                                  badge,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: AppColors.brand,
                                  ),
                                ),
                              Text(
                                venue.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                venue.locationLabel(context.l10n),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                '★ ${venue.ratingLabel(context.l10n)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: favorite
                      ? context.l10n.removeFromFavourites
                      : context.l10n.addToFavourites2,
                  icon: Icon(
                    favorite ? Icons.favorite : Icons.favorite_border,
                    color: AppColors.brand,
                  ),
                  onPressed: () => togglePlaceFavorite(context, ref, venue.id),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (quotes.isNotEmpty) ...[
              Text(
                '${resultFilters['date']} · ${context.l10n.minutes('${quotes.first.resource.durations.first}', quotes.first.resource.durations.first)} · ${tr('توقيت الرياض', 'Riyadh time')}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final quote in quotes)
                    ActionChip(
                      backgroundColor: AppColors.soft,
                      label: Text(
                        '${quote.slot.timeLabel(context.l10n)} · ${context.l10n.sar2(formatNumber(quote.slot.price, context.l10n.localeName))}',
                      ),
                      onPressed: busy || paging || previousResults
                          ? null
                          : () => context.push(
                              '/slot-checkout',
                              extra: SlotCheckout(
                                venue,
                                quote.resource,
                                quote.slot,
                              ),
                            ),
                    ),
                ],
              ),
            ] else
              Text(
                venue.priceLabel(context.l10n),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            if (reasons.isNotEmpty && !previousResults)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '${tr('ليش يناسبك', 'Why it fits')}: ${reasons.join(' · ')}',
                ),
              ),
            Text(
              quotes.isNotEmpty
                  ? tr(
                      'اختر موعدًا لمراجعة الحجز. نتحقق من السعر والتوفر مرة ثانية قبل الإرسال.',
                      'Choose a time to review. We recheck availability and price on submission.',
                    )
                  : tr(
                      'التوفر والسعر النهائي يتأكدون عند اختيار الباقة أو الموعد.',
                      'Availability and final price are checked when you choose a package or time.',
                    ),
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(tr('اختيار للمقارنة', 'Select to compare')),
              value: checked,
              onChanged: busy || paging || (!checked && selected.length >= 2)
                  ? null
                  : (value) => setState(() {
                      if (value == true) {
                        selected[venue.id] = venue;
                      } else {
                        selected.remove(venue.id);
                      }
                    }),
            ),
            FilledButton(
              onPressed: busy || paging ? null : () => book(venue),
              child: Text(
                package
                    ? context.l10n.viewPackages
                    : context.l10n.chooseDateAndTime2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void cancelSearch() {
    preview = null;
    final wasBusy = busy;
    ++generation;
    setState(() {
      busy = false;
      paging = false;
      if (wasBusy) {
        error = tr(
          'تم إلغاء البحث. تقدر تعيد المحاولة.',
          'Search cancelled. You can try again.',
        );
      } else {
        pageError = tr(
          'تم إلغاء تحميل الأماكن. تقدر تعيد المحاولة.',
          'Loading cancelled. You can try again.',
        );
      }
    });
  }

  Widget resultArea() {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return AnimatedSize(
      duration: duration,
      alignment: AlignmentDirectional.topStart,
      child: AnimatedSwitcher(
        duration: duration,
        child: venues.isNotEmpty
            ? KeyedSubtree(
                key: ValueKey('ai-results-$resultsRevision'),
                child: recommendations(),
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget bubble(bool user, String text, {int? messageIndex}) => Align(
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
            if (!user &&
                messageIndex != null &&
                animatedReplies.contains(messageIndex))
              AiTypewriterText(
                key: ValueKey('ai-reply-$messageIndex'),
                text: text,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: AppColors.ink,
                ),
                animate: animatedReplies.contains(messageIndex),
                onComplete: () => animatedReplies.remove(messageIndex),
              )
            else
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
  Widget build(BuildContext context) {
    final neighborhood =
        ref.watch(locationProvider).address?.neighborhood.trim() ?? '';
    final name =
        ref.watch(authProvider).value?.name.split(' ').firstOrNull ?? '';
    final memory = ref.watch(aiMemoryProvider).asData?.value;
    final gymStarter = neighborhood.isEmpty
        ? context.l10n.gymNearbyForAround
        : context.l10n.gymInNeighborhoodForAround(neighborhood);
    ref.watch(categoriesProvider);
    ref.watch(amenitiesProvider);
    ref.listen(authProvider, (previous, next) {
      final token = next.value?.token;
      if (next.isLoading || token == owner) return;
      owner = token;
      clearConversation();
    });
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: PageHeading(context.l10n.mudmarAssistant)),
                IconButton(
                  tooltip: tr('محادثة جديدة', 'New chat'),
                  onPressed: busy || paging ? null : clearConversation,
                  icon: const Icon(Icons.add_comment_outlined),
                ),
                PopupMenuButton<String>(
                  color: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppColors.line),
                  ),
                  enabled: !busy && !paging,
                  tooltip: tr('المحادثات والإعدادات', 'Chats and settings'),
                  onSelected: (value) => requireAuth(context, () {
                    if (value == 'memory') {
                      editMemory(context, ref);
                    } else {
                      openPanel(AiPanel.values.byName(value));
                    }
                  }),
                  itemBuilder: (_) => [
                    for (final item in [
                      ('chats', Icons.history, tr('المحادثات', 'Chat history')),
                      (
                        'memory',
                        Icons.psychology_outlined,
                        tr('ذاكرة المساعد', 'Assistant memory'),
                      ),
                      (
                        'bookings',
                        Icons.calendar_month_outlined,
                        tr('حجوزاتي', 'My bookings'),
                      ),
                      (
                        'memberships',
                        Icons.card_membership,
                        tr('اشتراكاتي', 'Memberships'),
                      ),
                      ('repeat', Icons.replay, tr('احجز مجددًا', 'Book again')),
                      (
                        'alerts',
                        Icons.notifications_outlined,
                        tr('تنبيهاتي', 'My alerts'),
                      ),
                    ])
                      PopupMenuItem(
                        value: item.$1,
                        child: Row(
                          children: [
                            Icon(item.$2, color: AppColors.brand, size: 22),
                            const SizedBox(width: 12),
                            Flexible(child: Text(item.$3)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Expanded(
              child: ListView(
                key: const ValueKey('ai-conversation'),
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                children: [
                  if (messages.isEmpty) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: AppColors.lime,
                                child: Icon(
                                  Icons.auto_awesome,
                                  color: AppColors.brand,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  tr('هلا $name', 'Hi $name'),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.lime,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.l10n.letSFindYourIdealPlace,
                            style: const TextStyle(
                              fontSize: 22,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (memory != null)
                            TextButton.icon(
                              icon: const Icon(Icons.arrow_forward),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.lime,
                              ),
                              onPressed: () => send(
                                tr(
                                  'اقترح لي حسب تفضيلاتي المحفوظة',
                                  'Suggest something based on my saved preferences',
                                ),
                              ),
                              label: Text(
                                memory,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in [
                          (
                            Icons.fitness_center,
                            tr('ألقى نادي', 'Find a gym'),
                            tr('أبحث عن نادي رياضي', 'Find me a gym'),
                          ),
                          (
                            Icons.sports_tennis,
                            tr('أحجز ملعب', 'Book a court'),
                            tr('أبي أحجز ملعب', 'I want to book a court'),
                          ),
                          (
                            Icons.pool,
                            tr('ألقى مسبح', 'Find a pool'),
                            tr(
                              'أبحث عن مكان فيه مسبح',
                              'Find a venue with a pool',
                            ),
                          ),
                          (
                            Icons.auto_awesome,
                            tr('ساعدني أختار', 'Help me choose'),
                            tr(
                              'ساعدني أختار مكان مناسب، اسألني سؤال واحد كل مرة',
                              'Help me choose a venue. Ask one question at a time',
                            ),
                          ),
                        ])
                          ActionChip(
                            avatar: Icon(option.$1, size: 18),
                            label: Text(option.$2),
                            onPressed: () => send(option.$3),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (final item in [
                          (
                            AiPanel.upcoming,
                            Icons.event_available,
                            tr('حجوزاتي القادمة', 'Upcoming courts'),
                          ),
                          (
                            AiPanel.repeat,
                            Icons.replay,
                            tr('احجز مجددًا', 'Book again'),
                          ),
                        ])
                          Expanded(
                            child: TextButton.icon(
                              onPressed: () => requireAuth(
                                context,
                                () => openPanel(item.$1),
                              ),
                              icon: Icon(item.$2, size: 18),
                              label: Text(item.$3),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.l10n.youCouldStartWith,
                      style: TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 14),
                    for (final starter in [
                      gymStarter,
                      tr(
                        'وش أقرب موعد بادل اليوم؟',
                        'Earliest available padel court today',
                      ),
                      context.l10n.aPoolAndSaunaAreMyTop,
                      context.l10n.iDLikeToBookACourt,
                    ]) ...[
                      reply(starter, () => send(starter)),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      tr(
                        'نحفظ آخر ١٠٠ رسالة من كل محادثة في حسابك. تقدر تحذفها من المحادثات.',
                        'Your account keeps the latest 100 messages per chat. Delete a chat in History.',
                      ),
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                  if (preferences.isNotEmpty) preferenceChips(),
                  if (saveFailed)
                    TextButton.icon(
                      icon: const Icon(Icons.cloud_off_outlined),
                      onPressed: saveChat,
                      label: Text(
                        tr(
                          'تعذّر الحفظ · أعد المحاولة',
                          'Chat not saved · Retry',
                        ),
                      ),
                    ),
                  for (var index = 0; index < messages.length; index++) ...[
                    bubble(
                      messages[index].user,
                      messages[index].text,
                      messageIndex: index,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (preview != null) bubble(false, preview!),
                  if (busy || paging)
                    AiSearchFeedback(
                      key: ValueKey('ai-progress-$generation'),
                      stage: busy
                          ? AiSearchStage.interpreting
                          : nextPage == 1
                          ? AiSearchStage.searching
                          : AiSearchStage.loadingMore,
                      refining: venues.isNotEmpty && previousResults,
                      onCancel: cancelSearch,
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
                      () => retryMessage == null
                          ? searchPreferences(preferences)
                          : send(retryMessage!, retry: true),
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
                    bubble(false, noMatchSummary),
                    const SizedBox(height: 14),
                    recoveryActions(),
                  ],
                  if (previousResults && venues.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        tr(
                          'النتائج السابقة — لم يتم تحديثها لتفضيلاتك الجديدة بعد.',
                          'Previous results — these have not yet been updated for your new preferences.',
                        ),
                      ),
                    ),
                  if (venues.isNotEmpty) ...[
                    if (!previousResults && resultTotal != null)
                      Text(
                        tr(
                          'لقينا ${formatNumber(resultTotal!, context.l10n.localeName)} مكان ضمن ${formatNumber(aiSearchRadius(resultFilters), context.l10n.localeName)} كم',
                          '${formatNumber(resultTotal!, context.l10n.localeName)} places within ${formatNumber(aiSearchRadius(resultFilters), context.l10n.localeName)} km',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    Text(
                      previousResults
                          ? tr(
                              'نتائج بحثك السابق',
                              'Results from your previous search',
                            )
                          : context
                                .l10n
                                .resultsMatchYourPreferencesFinalAvailabilityAnd,
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    if (!previousResults &&
                        venues.any((v) => v.point != null) &&
                        ref.watch(mapsConfiguredProvider).value == true)
                      AiResultMap(
                        venues: venues,
                        key: ValueKey(resultsRevision),
                      ),
                    const SizedBox(height: 14),
                  ],
                  resultArea(),
                  if (venues.isNotEmpty || busy || paging)
                    const SizedBox(height: 14),
                  if (pageError != null) ...[
                    Text(pageError!),
                    reply(context.l10n.reloadPlaces, more),
                  ],
                  if (nextPage != null && !paging && pageError == null)
                    Text(
                      tr('اسحب لعرض أماكن أكثر', 'Swipe to see more places'),
                      textAlign: TextAlign.center,
                    ),
                  if (query == null &&
                      preferences.isNotEmpty &&
                      !busy &&
                      pendingQuestion == null &&
                      pendingLocationQuery == null)
                    reply(
                      tr('تحديث النتائج', 'Refresh results'),
                      () => searchPreferences(preferences),
                    ),
                  if (selected.length == 2) inlineComparison(),
                  if (venues.length >= 2)
                    reply(
                      '${tr('قارن اختياراتي', 'Compare my choices')} (${selected.length}/2)',
                      () {
                        if (selected.length != 2) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                tr(
                                  'اختر مكانين من النتائج للمقارنة',
                                  'Select two venues to compare',
                                ),
                              ),
                            ),
                          );
                          return;
                        }
                        context.push(
                          '/compare',
                          extra: selected.values.toList(),
                        );
                      },
                    ),
                  if (messages.isNotEmpty &&
                      !busy &&
                      !paging &&
                      error == null &&
                      pageError == null &&
                      (pendingLocationQuery != null ||
                          query == null ||
                          venues.isNotEmpty)) ...[
                    const SizedBox(height: 10),
                    contextualActions(),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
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
                      onPressed: busy || paging ? null : () => send(input.text),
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
}
