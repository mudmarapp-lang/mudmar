import 'dart:async';
import 'dart:developer';
import 'dart:ui';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/listing_entity.dart';
import '../controllers/listings_controller.dart';
import '../providers/featured_listings_provider.dart';
import '../widgets/listing_card.dart';
import '../widgets/search_listing_card.dart';
import '../../../../core/widgets/empty_state_widget.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String? category;
  final LatLng? initialLocation;
  final double? initialRadius;

  const SearchScreen({
    super.key,
    this.category,
    this.initialLocation,
    this.initialRadius,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String? _selectedDuration;
  String? _selectedGender;
  bool _is24h = false;
  String? _selectedSort;
  double? _minPrice;
  double? _maxPrice;
  double? _minRating;
  LatLng? _pinpointLocation;
  double? _searchRadiusKm;
  String? _cityName;

  final _heroKey = GlobalKey();
  final _textFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Fetch listings for the given category if provided
    if (widget.category != null) {
      Future.microtask(() {
        if (mounted) {
          ref
              .read(listingsControllerProvider.notifier)
              .fetchListings(category: widget.category);
        }
      });
    }

    if (widget.initialLocation != null && widget.initialRadius != null) {
      _pinpointLocation = widget.initialLocation;
      _searchRadiusKm = widget.initialRadius;
      
      // Also fetch based on this location if needed, or _fetchWithFilters will be called
      Future.microtask(() {
        if (mounted) {
          _fetchWithFilters();
        }
      });
    }

    // MUST wait for the route transition to completely finish!
    // If you request focus during the transition, Flutter's Navigator will dismiss the keyboard
    // while the FocusNode keeps focus (causing the 'invisible keyboard' bug).
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted && widget.category == null) {
        _searchFocusNode.requestFocus();
      }
    });
    _searchFocusNode.addListener(() {
      log('requestFocus: ${_searchFocusNode.hasFocus}', name: "SearchScreen");
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchWithFilters({bool isRefresh = false}) async {
    final query = _searchController.text.trim();
    final future = ref
        .read(listingsControllerProvider.notifier)
        .fetchListings(
          query: query.isEmpty ? null : query,
          sort: _selectedSort,
          category: widget.category,
          isRefresh: isRefresh,
        );
    setState(() {});
    return future;
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchWithFilters(isRefresh: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final listingsState = ref.watch(listingsControllerProvider);
    final featuredState = ref.watch(featuredListingsProvider);

    int resultsCount = 0;
    listingsState.whenData((listings) {
      resultsCount = _getFilteredListings(listings).length;
    });

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(featuredListingsProvider);
          final fetchFeatured = ref.read(featuredListingsProvider.future);
          final fetchListings = _fetchWithFilters(isRefresh: true);
          try {
            await Future.wait([fetchFeatured, fetchListings]);
          } catch (_) {}
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              pinned: true,
              elevation: 0,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              toolbarHeight: 0,
              flexibleSpace: ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(color: AppColors.pageBg.withOpacity(0.85)),
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(180),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSearchHeader(context),
                    _buildFilterChips(resultsCount),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            ..._buildSearchResultsSlivers(listingsState, featuredState),
          ],
        ),
      ),
    );
  }

  List<ListingEntity> _getFilteredListings(List<ListingEntity> listings) {
    return listings.where((listing) {
      // 1. Duration (Package duration)
      if (_selectedDuration != null) {
        final hasMatchingPackage =
            listing.packages?.any((pkg) {
              return pkg.duration == _selectedDuration;
            }) ??
            false;

        if (!hasMatchingPackage) return false;
      }

      // 2. Gender section
      if (_selectedGender != null) {
        final amenities = listing.amenities ?? [];
        if (_selectedGender == 'men' &&
            !amenities.contains('men_section') &&
            !amenities.contains('men')) {
          if (amenities.contains('women_section') &&
              !amenities.contains('men_section')) {
            return false;
          }
        }
      }

      // 3. 24h
      if (_is24h) {
        if (listing.is24Hours != true) return false;
      }

      // 4. Price range (local filter)
      if (_minPrice != null || _maxPrice != null) {
        final minP = _minPrice ?? 0;
        final maxP = _maxPrice ?? double.infinity;

        bool matchesPrice = false;
        if (listing.packages != null && listing.packages!.isNotEmpty) {
          matchesPrice = listing.packages!.any(
            (pkg) => pkg.price >= minP && pkg.price <= maxP,
          );
        } else if (listing.startingPrice != null) {
          matchesPrice =
              listing.startingPrice! >= minP && listing.startingPrice! <= maxP;
        } else {
          matchesPrice =
              minP == 0; // If no price data, only match if minPrice is 0
        }
        if (!matchesPrice) return false;
      }

      // 5. Rating filter
      if (_minRating != null) {
        if (listing.averageRating < _minRating!) return false;
      }

      // 6. Location & Radius filter
      if (_pinpointLocation != null && _searchRadiusKm != null) {
        if (listing.location == null ||
            listing.location!.lat == null ||
            listing.location!.lng == null) {
          return false;
        }
        final distanceInMeters = const Distance().as(
          LengthUnit.Meter,
          _pinpointLocation!,
          LatLng(listing.location!.lat!, listing.location!.lng!),
        );
        if (distanceInMeters > _searchRadiusKm! * 1000) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Widget _buildSearchHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // Top Search Box (Matches Design)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.brand.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.pop(),
                  child: const Icon(
                    Icons.arrow_back_ios,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                if (_cityName != null)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 14,
                          color: AppColors.brand,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _cityName!,
                          style: AppTypography.textXs.copyWith(
                            color: Colors.white,
                            fontWeight: AppTypography.fontBold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _cityName = null;
                              _pinpointLocation = null;
                              _searchRadiusKm = null;
                            });
                          },
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: TextField(
                    key: _textFieldKey,
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    style: AppTypography.textSm.copyWith(
                      color: AppColors.white,
                    ),
                    decoration: InputDecoration(
                      hintText: tr('common.searchPlaceholder'),
                      hintStyle: AppTypography.textSm.copyWith(
                        color: AppColors.textMuted,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
                if (_searchController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                    child: const Icon(
                      Icons.close,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Action Buttons Row (Map, Filter, Sort)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildActionButton(
                icon: Icons.map,
                label: _searchRadiusKm != null
                    ? '${_searchRadiusKm!.toInt()} كم'
                    : tr('common.mapBtn'),
                isActive: _searchRadiusKm != null,
                onTap: () async {
                  final result = await context.push<Map<String, dynamic>>(
                    '/search/map',
                    extra: {
                      'initialLocation': _pinpointLocation,
                      'initialRadius': _searchRadiusKm,
                    },
                  );
                  if (result != null) {
                    final loc = result['location'] as LatLng?;
                    setState(() {
                      _pinpointLocation = loc;
                      _searchRadiusKm = result['radius'] as double?;
                    });

                    if (loc != null) {
                      String cityStr = tr('common.selectedLocation');
                      try {
                        List<Placemark> placemarks =
                            await placemarkFromCoordinates(
                              loc.latitude,
                              loc.longitude,
                            );
                        if (placemarks.isNotEmpty) {
                          final p = placemarks.first;
                          final resolved = p.locality?.isNotEmpty == true
                              ? p.locality
                              : p.subAdministrativeArea?.isNotEmpty == true
                              ? p.subAdministrativeArea
                              : p.administrativeArea?.isNotEmpty == true
                              ? p.administrativeArea
                              : p.name;
                          if (resolved != null && resolved.isNotEmpty) {
                            cityStr = resolved;
                          }
                        }
                      } catch (e) {
                        log("Geocoding error: $e", name: "SearchScreen");
                      }
                      setState(() {
                        _cityName = cityStr;
                      });
                    } else {
                      setState(() {
                        _cityName = null;
                      });
                    }
                  }
                },
              ),
              _buildActionButton(
                icon: Icons.filter_alt_rounded,
                label: tr('common.filterBtn'),
                onTap: () => _showFilterBottomSheet(context),
              ),
              _buildActionButton(
                icon: Icons.sort,
                label: tr('common.sort'),
                onTap: () => _showSortBottomSheet(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    final color = isActive ? AppColors.brand : Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.textSm.copyWith(
              color: color,
              fontWeight: AppTypography.fontBold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(int resultsCount) {
    // Quick filter capsules matching design

    String getRatingLabel() {
      if (_minRating == null) return tr('common.rating');
      if (_minRating == 5.0) return '${tr('reviews.excellent')} $resultsCount+';
      if (_minRating == 4.0) return '${tr('reviews.veryGood')} $resultsCount+';
      if (_minRating == 3.0) return '${tr('reviews.good')} $resultsCount+';
      return '${tr('common.rating')} ${_minRating!.toInt()} ⭐️';
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          _buildFilterChip(
            label: getRatingLabel(),
            isActive: _minRating != null,
            onTap: () => _showRatingBottomSheet(context),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: tr('common.filter24h'),
            isActive: _is24h,
            onTap: () {
              setState(() {
                _is24h = !_is24h;
              });
              _fetchWithFilters();
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: '${widget.category ?? tr('common.all')} $resultsCount',
            isActive: true,
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    IconData? icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.brand.withOpacity(0.1) : AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppColors.brand : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isActive ? AppColors.brand : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.textSm.copyWith(
                color: isActive ? AppColors.brand : AppColors.white,
                fontWeight: isActive
                    ? AppTypography.fontMedium
                    : AppTypography.fontMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSearchResultsSlivers(
    AsyncValue<List<ListingEntity>> listingsState,
    AsyncValue<List<ListingEntity>> featuredState,
  ) {
    log("listingsState: ${listingsState.value?.length}", name: "SearchScreen");
    return listingsState.when(
      data: (listings) {
        log("listings: ${listings.length}", name: "SearchScreen");
        final query = _searchController.text.toLowerCase();
        log("query: $query", name: "SearchScreen");

        final filteredListings = _getFilteredListings(listings);

        if (filteredListings.isEmpty) {
          final isLocationFilterActive = _pinpointLocation != null;

          return featuredState.when(
            data: (featuredListings) {
              final bannerWidget = Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.brand.withOpacity(0.1),
                  border: Border.all(color: AppColors.brand.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.brand),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isLocationFilterActive
                            ? 'لا توجد نوادي أو منشآت في النطاق المحدد. نستعرض لك المنشآت المميزة.'
                            : 'لا توجد نتائج مطابقة لبحثك. نستعرض لك المنشآت المميزة.',
                        style: AppTypography.textSm.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              if (featuredListings.isEmpty) {
                return [
                  SliverToBoxAdapter(child: bannerWidget),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: EmptyStateWidget(
                        icon: Icons.search_off_outlined,
                        title: tr('common.noResults'),
                        subtitle: tr('home.noListingsDesc'),
                      ),
                    ),
                  ),
                ];
              }

              return _buildListingsListSlivers(
                featuredListings,
                isFeatured: true,
                topBanner: bannerWidget,
              );
            },
            loading: () => [
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, _) => [
              SliverFillRemaining(
                child: Center(
                  child: Text(
                    tr('common.error'),
                    style: AppTypography.textSm.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return _buildListingsListSlivers(filteredListings);
      },
      loading: () => [
        const SliverFillRemaining(
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (error, _) => [
        SliverFillRemaining(
          child: Center(
            child: Text(
              tr('common.error'),
              style: AppTypography.textSm.copyWith(color: AppColors.danger),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildListingsListSlivers(
    List<ListingEntity> listings, {
    bool isFeatured = false,
    Widget? topBanner,
  }) {
    return [
      if (topBanner != null) SliverToBoxAdapter(child: topBanner),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Text(
            isFeatured
                ? tr('home.featuredFacilities')
                : '${listings.length} ${tr('common.results')}',
            style: AppTypography.textSm.copyWith(
              color: AppColors.textMuted,
              fontWeight: AppTypography.fontBold,
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final listing = listings[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: SearchListingCard(
                listing: listing,
                onTap: () =>
                    context.push('/listings/${listing.slug ?? listing.id}'),
              ),
            );
          }, childCount: listings.length),
        ),
      ),
    ];
  }

  Widget _buildGlassmorphismBottomSheet({required Widget child}) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: Container(
        padding: const EdgeInsets.all(24.0),
        decoration: BoxDecoration(
          color: AppColors.pageBg.withOpacity(0.8),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              child,
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _showFilterBottomSheet(BuildContext context) {
    // For now, reuse the price bottom sheet, or create a master filter sheet
    // We will just show the price bottom sheet as a placeholder for the master filter
    _showPriceBottomSheet(context);
  }

  void _showDurationBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final durations = ['month', 'quarter', 'half_year', 'year'];
        return _buildGlassmorphismBottomSheet(
          child: Column(
            children: [
              ...durations.map((duration) {
                final isSelected = _selectedDuration == duration;
                return ListTile(
                  title: Text(
                    tr('common.$duration'),
                    style: TextStyle(
                      color: isSelected ? AppColors.brand : Colors.white,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: AppColors.brand)
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedDuration = _selectedDuration == duration
                          ? null
                          : duration;
                    });
                    Navigator.pop(context);
                  },
                );
              }),
              if (_selectedDuration != null) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedDuration = null;
                    });
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: Text(
                    tr('common.clear'),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showSortBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final sorts = ['relevance', 'rating', 'price'];
        return _buildGlassmorphismBottomSheet(
          child: Column(
            children: [
              ...sorts.map((sort) {
                final isSelected = (_selectedSort ?? 'relevance') == sort;
                return ListTile(
                  title: Text(
                    tr('common.sort_$sort'),
                    style: TextStyle(
                      color: isSelected ? AppColors.brand : Colors.white,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: AppColors.brand)
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedSort = sort == 'relevance' ? null : sort;
                    });
                    _fetchWithFilters();
                    Navigator.pop(context);
                  },
                );
              }),
              if (_selectedSort != null && _selectedSort != 'relevance') ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedSort = null;
                    });
                    _fetchWithFilters();
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: Text(
                    tr('common.clear'),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showRatingBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final ratings = [
          {'label': tr('common.all'), 'value': null},
          {'label': tr('common.excellent5Stars'), 'value': 5.0},
          {'label': tr('common.veryGood4Stars'), 'value': 4.0},
          {'label': tr('common.good3Stars'), 'value': 3.0},
        ];
        return StatefulBuilder(
          builder: (context, setModalState) {
            return _buildGlassmorphismBottomSheet(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('common.rating'),
                    style: AppTypography.textLg.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...ratings.map((rating) {
                    final isSelected = _minRating == rating['value'];
                    return ListTile(
                      title: Text(
                        rating['label'] as String,
                        style: TextStyle(
                          color: isSelected ? AppColors.brand : Colors.white,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check, color: AppColors.brand)
                          : null,
                      onTap: () {
                        setState(() {
                          _minRating = rating['value'] as double?;
                        });
                        _fetchWithFilters();
                        Navigator.pop(context);
                      },
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPriceBottomSheet(BuildContext context) {
    double tempMin = _minPrice ?? 0;
    double tempMax = _maxPrice ?? 5000;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return _buildGlassmorphismBottomSheet(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('common.priceRange'),
                    style: AppTypography.textLg.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${tempMin.toInt()} ${tr('common.currencySar')}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        '${tempMax.toInt()} ${tr('common.currencySar')}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                  RangeSlider(
                    values: RangeValues(tempMin, tempMax),
                    min: 0,
                    max: 10000,
                    divisions: 100,
                    activeColor: AppColors.brand,
                    inactiveColor: Colors.white.withOpacity(0.2),
                    labels: RangeLabels(
                      '${tempMin.toInt()}',
                      '${tempMax.toInt()}',
                    ),
                    onChanged: (values) {
                      setModalState(() {
                        tempMin = values.start;
                        tempMax = values.end;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _minPrice = tempMin;
                        _maxPrice = tempMax;
                      });
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      tr('common.apply'),
                      style: const TextStyle(color: Colors.black),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _minPrice = null;
                        _maxPrice = null;
                      });
                      Navigator.pop(context);
                    },
                    style: TextButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Text(
                      tr('common.clear'),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
