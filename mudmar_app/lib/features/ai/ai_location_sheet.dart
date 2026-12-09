import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design/app_theme.dart';
import '../../core/location/address_service.dart';
import '../../core/location/place_search_service.dart';
import '../../l10n/localization.dart';
import '../discovery/presentation/discovery_controller.dart';

class AiLocationChoice {
  const AiLocationChoice({this.place, this.placeId, this.name});
  final String? placeId, name;
  // A null place means the user explicitly chose current GPS location.
  final ResolvedLocation? place;
}

class AiLocationSheet extends ConsumerStatefulWidget {
  const AiLocationSheet({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  ConsumerState<AiLocationSheet> createState() => _AiLocationSheetState();
}

class _AiLocationSheetState extends ConsumerState<AiLocationSheet> {
  final text = TextEditingController();
  late final PlaceSearchService places;
  Timer? debounce;
  int revision = 0;
  bool searching = false, resolving = false;
  List<PlaceSuggestion> suggestions = [];
  String? error;

  @override
  void initState() {
    super.initState();
    places = ref.read(placeSearchServiceProvider);
    if (widget.initialQuery.isNotEmpty) {
      text.text = widget.initialQuery;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) changed(widget.initialQuery, immediate: true);
      });
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    text.dispose();
    unawaited(places.endSession().catchError((Object _) {}));
    super.dispose();
  }

  void changed(String value, {bool immediate = false}) {
    debounce?.cancel();
    final request = ++revision;
    setState(() {
      suggestions = [];
      error = null;
      resolving = false;
      searching = value.trim().isNotEmpty;
    });
    if (value.trim().isEmpty) return;
    if (immediate) {
      search(value.trim(), request);
    } else {
      debounce = Timer(
        const Duration(milliseconds: 350),
        () => search(value.trim(), request),
      );
    }
  }

  Future<void> search(String value, int request) async {
    try {
      final results = await places.search(value);
      if (!mounted || request != revision) return;
      setState(() {
        suggestions = results;
        searching = false;
        error = null;
      });
    } catch (_) {
      if (!mounted || request != revision) return;
      setState(() {
        searching = false;
        error = context.l10n.unableToSearchForPlacesPleaseTry;
      });
    }
  }

  Future<void> choose(PlaceSuggestion suggestion) async {
    debounce?.cancel();
    final request = ++revision;
    FocusScope.of(context).unfocus();
    setState(() {
      searching = false;
      resolving = true;
      error = null;
    });
    try {
      final result = await places.resolve(suggestion);
      if (!mounted || request != revision) return;
      Navigator.pop(
        context,
        AiLocationChoice(
          place: result,
          placeId: suggestion.id,
          name: suggestion.title,
        ),
      );
    } catch (_) {
      if (!mounted || request != revision) return;
      setState(() {
        resolving = false;
        error = context.l10n.unableToLocateThisPlaceChooseA;
      });
    }
  }

  Widget emptyPlaceholder({required bool noResults}) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Center(
      child: SingleChildScrollView(
        key: ValueKey(
          noResults ? 'ai-location-no-results' : 'ai-location-empty',
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.soft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  noResults
                      ? Icons.search_off_rounded
                      : Icons.location_on_outlined,
                  size: 30,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                noResults
                    ? (ar ? 'ما لقينا موقع بهذا الاسم' : 'No locations found')
                    : (ar
                          ? 'وين تبي تبحث؟'
                          : 'Where would you like to search?'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                noResults
                    ? (ar
                          ? 'جرّب اسم مدينة أو حي آخر، أو استخدم موقعك الحالي.'
                          : 'Try another city or neighborhood, or use your current location.')
                    : (ar
                          ? 'اكتب اسم مدينة أو حي، ثم اختر موقع البحث.'
                          : 'Enter a city or neighborhood, then choose a search location.'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final available =
        MediaQuery.sizeOf(context).height -
        bottom -
        MediaQuery.paddingOf(context).vertical -
        48;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
        child: SizedBox(
          height: (available * .85).clamp(0, 520).toDouble(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.whereDoYouPreferToTrain,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('ai-location-search'),
                controller: text,
                maxLength: 100,
                textInputAction: TextInputAction.search,
                onChanged: changed,
                onSubmitted: (value) => changed(value, immediate: true),
                decoration: InputDecoration(
                  hintText: context.l10n.searchForACityOrNeighbourhood,
                  counterText: '',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: text.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: ar ? 'مسح البحث' : 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            text.clear();
                            changed('');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: searching || resolving
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              resolving
                                  ? (ar
                                        ? 'أحدّد الموقع…'
                                        : 'Locating this place…')
                                  : (ar
                                        ? 'أبحث عن المواقع…'
                                        : 'Searching locations…'),
                            ),
                          ],
                        ),
                      )
                    : error != null
                    ? SingleChildScrollView(
                        child: Column(
                          children: [
                            Text(error!, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: () =>
                                  changed(text.text, immediate: true),
                              child: Text(context.l10n.tryAgain),
                            ),
                          ],
                        ),
                      )
                    : suggestions.isNotEmpty
                    ? ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          for (final suggestion in suggestions)
                            Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: const Icon(
                                        Icons.location_on_outlined,
                                        color: AppColors.brand,
                                      ),
                                      title: Text(suggestion.title),
                                      subtitle: suggestion.subtitle.isEmpty
                                          ? null
                                          : Text(suggestion.subtitle),
                                    ),
                                    Text(
                                      ar
                                          ? 'البحث ضمن ١٥ كم من هذا الموقع'
                                          : 'Search within 15 km of this location',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    FilledButton.icon(
                                      onPressed: () => choose(suggestion),
                                      icon: const Icon(Icons.check),
                                      label: Text(
                                        ar
                                            ? 'تأكيد الموقع'
                                            : 'Confirm location',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      )
                    : emptyPlaceholder(noResults: text.text.trim().isNotEmpty),
              ),
              if (suggestions.isNotEmpty && !searching && !resolving)
                const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    'Google Places',
                    style: TextStyle(fontSize: 11, color: AppColors.muted),
                  ),
                ),
              const Divider(height: 20),
              TextButton.icon(
                onPressed: resolving
                    ? null
                    : () => Navigator.pop(context, const AiLocationChoice()),
                icon: const Icon(Icons.my_location),
                label: Text(context.l10n.useMyCurrentLocation),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
