import 'dart:developer';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:dio/dio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../categories/presentation/providers/categories_provider.dart';
import '../../../listings/presentation/providers/featured_listings_provider.dart';
import '../../../listings/presentation/providers/most_searched_listings_provider.dart';
import '../../../listings/presentation/widgets/home_listing_card.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/di/auth_state_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _resolvedCityName;
  bool _isLocatingCity = true;
  String? _selectedCategoryName;
  String? _selectedCategorySlug;
  final ScrollController _featuredScrollController = ScrollController();
  final ScrollController _mostSearchedScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _getUserCity();
  }

  @override
  void dispose() {
    _featuredScrollController.dispose();
    _mostSearchedScrollController.dispose();
    super.dispose();
  }

  String get displayCity {
    if (_isLocatingCity) return tr('home.locating');
    return _resolvedCityName ?? tr('home.defaultCity');
  }

  String get displayCategory {
    return _selectedCategoryName ?? tr('home.allActivities');
  }

  Future<void> _getUserCity() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return _getCityFromIP();
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return _getCityFromIP();
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return _getCityFromIP();
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );

      await setLocaleIdentifier(
        context.locale.languageCode == 'ar' ? 'ar_SA' : 'en_US',
      );
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        if (mounted) {
          setState(() {
            _resolvedCityName =
                placemarks.first.locality ??
                placemarks.first.administrativeArea;
            _isLocatingCity = false;
          });
        }
      } else {
        return _getCityFromIP();
      }
    } catch (e) {
      log('Error getting location: $e');
      return _getCityFromIP();
    }
  }

  Future<void> _getCityFromIP() async {
    try {
      final dio = Dio();
      final response = await dio.get('https://freeipapi.com/api/json');
      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _resolvedCityName = response.data['cityName'];
            _isLocatingCity = false;
          });
        }
      } else {
        throw Exception('API status not success');
      }
    } catch (e) {
      log('IP Location fallback failed: $e');
      if (mounted) {
        setState(() {
          _isLocatingCity = false;
          _resolvedCityName = null;
        });
      }
    }
  }

  void _showCategoryBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Consumer(
          builder: (context, ref, _) {
            final categoriesState = ref.watch(categoriesProvider);
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF14171A).withOpacity(0.6),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    border: Border.all(color: Colors.white24, width: 1),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white30,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          tr('home.chooseActivityType'),
                          style: AppTypography.textXl.copyWith(
                            fontWeight: AppTypography.fontBold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 24),
                        categoriesState.when(
                          data: (categories) {
                            return Expanded(
                              child: ListView.separated(
                                itemCount: categories.length + 1,
                                separatorBuilder: (context, index) =>
                                    const Divider(color: Colors.white12),
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return ListTile(
                                      title: Text(
                                        tr('home.allActivities'),
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      trailing: _selectedCategorySlug == null
                                          ? const Icon(
                                              Icons.check,
                                              color: AppColors.brand,
                                            )
                                          : null,
                                      onTap: () {
                                        setState(() {
                                          _selectedCategoryName = null;
                                          _selectedCategorySlug = null;
                                        });
                                        context.pop();
                                      },
                                    );
                                  }

                                  final category = categories[index - 1];
                                  final isSelected =
                                      _selectedCategorySlug == category.slug;
                                  return ListTile(
                                    title: Text(
                                      category.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    trailing: isSelected
                                        ? const Icon(
                                            Icons.check,
                                            color: AppColors.brand,
                                          )
                                        : null,
                                    onTap: () {
                                      setState(() {
                                        _selectedCategoryName = category.name;
                                        _selectedCategorySlug = category.slug;
                                      });
                                      context.pop();
                                    },
                                  );
                                },
                              ),
                            );
                          },
                          loading: () => SafeArea(
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.brand,
                              ),
                            ),
                          ),
                          error: (e, _) => SafeArea(
                            child: Center(
                              child: Text(
                                tr('home.errorLoadingActivities'),
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final featuredListingsState = ref.watch(featuredListingsProvider);
    final mostSearchedListingsState = ref.watch(mostSearchedListingsProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: AppColors.cardBg,
          onRefresh: () async {
            ref.invalidate(categoriesProvider);
            ref.invalidate(featuredListingsProvider);
            ref.invalidate(mostSearchedListingsProvider);
            await Future.delayed(const Duration(milliseconds: 100));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                _buildSearchBox(),
                if (!authState.isAuthenticated) _buildGuestLoginSection(),
                _buildListingsSection(
                  title: tr('home.recommendedClubs'),
                  subtitle: '${tr('home.near')} ${displayCity}',
                  state: featuredListingsState,
                  scrollController: _featuredScrollController,
                ),
                _buildListingsSection(
                  title: tr('home.mostSearchedThisWeek'),
                  subtitle: null,
                  state: mostSearchedListingsState,
                  scrollController: _mostSearchedScrollController,
                ),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // const SizedBox(width: 40), // Spacer for centering
          // Center Logo
          Text(
            tr("common.appName"),
            style: AppTypography.text2xl.copyWith(
              fontWeight: AppTypography.fontBlack,
              color: Colors.white,
              fontSize: 24,
            ),
          ),

          // Notification Icon with badge
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF14171A),
          borderRadius: BorderRadius.circular(16),
          // border: Border.all(color: AppColors.brand, width: 1.5),
        ),
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
              // City Row
              ListTile(
                onTap: () async {
                  final result = await context.push<Map<String, dynamic>>(
                    '/search/map',
                  );
                  if (result != null && result['location'] != null) {
                    context.push(
                      '/search',
                      extra: {
                        'location': result['location'],
                        'radius': result['radius'] ?? 10.0,
                      },
                    );
                  }
                },
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: Text(
                  tr('home.city'),
                  style: AppTypography.textXs.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                subtitle: Text(
                  displayCity,
                  style: AppTypography.textLg.copyWith(
                    color: Colors.white,
                    fontWeight: AppTypography.fontBold,
                  ),
                ),
                leading: const Icon(
                  Icons.location_on,
                  color: Colors.pinkAccent,
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
              // Category Row
              ListTile(
                onTap: _showCategoryBottomSheet,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: Text(
                  tr('home.activityType'),
                  style: AppTypography.textXs.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                subtitle: Text(
                  displayCategory,
                  style: AppTypography.textLg.copyWith(
                    color: Colors.white,
                    fontWeight: AppTypography.fontBold,
                  ),
                ),
                leading: const Icon(
                  Icons.sports_gymnastics,
                  color: Colors.orange,
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ),
              // Search Button
              InkWell(
                onTap: () {
                  context.push(
                    '/search',
                    extra: {'category': _selectedCategorySlug},
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: const BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(14),
                    ),
                  ),
                  child: Text(
                    tr('home.searchForClub'),
                    textAlign: TextAlign.center,
                    style: AppTypography.textLg.copyWith(
                      color: Colors.black,
                      fontWeight: AppTypography.fontBold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuestLoginSection() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2024),
          borderRadius: BorderRadius.circular(16),
          // border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end, // RTL
                children: [
                  Text(
                    tr('home.loginAndSaveFavorites'),
                    style: AppTypography.textLg.copyWith(
                      color: Colors.white,
                      fontWeight: AppTypography.fontBold,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('home.comparePricesAndOffers'),
                    style: AppTypography.textSm.copyWith(
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.push('/login');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: Text(
                      tr('common.login'),
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.brand.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.star, color: AppColors.brand, size: 40),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingsSection({
    required String title,
    String? subtitle,
    required AsyncValue state,
    required ScrollController scrollController,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.textXl.copyWith(
                          fontWeight: AppTypography.fontBold,
                          color: Colors.white,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: AppTypography.textSm.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    context.push('/search');
                  },
                  child: Text(
                    tr('common.viewAll'),
                    style: AppTypography.textSm.copyWith(
                      color: AppColors.brand,
                      fontWeight: AppTypography.fontBold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Horizontal List
          state.when(
            data: (listings) {
              if (listings.isEmpty) {
                return SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: EmptyStateWidget(
                      icon: Icons.search_off_outlined,
                      title: tr('common.noResults'),
                      subtitle: tr('home.noRecommendedClubs'),
                      isCompact: true,
                    ),
                  ),
                );
              }

              return SafeArea(
                child: Column(
                  children: [
                    SizedBox(
                      height: 280, // Height for the new card
                      child: ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        scrollDirection: Axis.horizontal,
                        itemCount: listings.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 16),
                        itemBuilder: (context, index) {
                          final listing = listings[index];
                          return HomeListingCard(
                            listing: listing,
                            onTap: () {
                              context.push(
                                '/listings/${listing.slug ?? listing.id}',
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Custom Scroll Indicator using a generic approach
                  ],
                ),
              );
            },
            loading: () => const SizedBox(
              height: 280,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            ),
            error: (error, _) {
              log('Featured Listings error: $error');
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    tr('common.errorLoadingData'),
                    style: AppTypography.textSm.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
