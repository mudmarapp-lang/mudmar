const fs = require('fs');
const path = require('path');
const base = 'c:/Users/shady atef/Documents/projects/Growth World/growth_world_app/lib/features';

function updateFile(relPath, replacer) {
  const p = path.join(base, relPath);
  if (!fs.existsSync(p)) return;
  let content = fs.readFileSync(p, 'utf8');
  content = replacer(content);
  fs.writeFileSync(p, content);
  console.log('Updated ' + relPath);
}

// 1. HomeScreen
updateFile('home/presentation/screens/home_screen.dart', c => {
  return c.replace('child: SingleChildScrollView(', 
`child: RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: AppColors.cardBg,
          onRefresh: () async {
            ref.invalidate(categoriesProvider);
            ref.invalidate(featuredListingsProvider);
            await Future.delayed(const Duration(milliseconds: 100));
          },
          child: SingleChildScrollView(`);
});

// 2. SearchScreen
updateFile('listings/presentation/screens/search_screen.dart', c => {
  return c.replace('Expanded(child: _buildSearchResults(listingsState, featuredState)),', 
`Expanded(
              child: RefreshIndicator(
                color: AppColors.brand,
                backgroundColor: AppColors.cardBg,
                onRefresh: () async {
                  _fetchWithFilters();
                  ref.invalidate(featuredListingsProvider);
                  await Future.delayed(const Duration(milliseconds: 100));
                },
                child: _buildSearchResults(listingsState, featuredState),
              ),
            ),`);
});

// 3. FavoritesScreen
updateFile('favorites/presentation/screens/favorites_screen.dart', c => {
  return c.replace('body: favoritesAsync.when(', 
`body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(favoritesProvider);
          await Future.delayed(const Duration(milliseconds: 100));
        },
        child: favoritesAsync.when(`).replace('loading: () => const Center(child: CircularProgressIndicator(color: AppColors.brand)),', 'loading: () => const Center(child: CircularProgressIndicator(color: AppColors.brand)),\n      ),');
});

// 4. OwnerDashboard
updateFile('owner_dashboard/presentation/screens/owner_dashboard_screen.dart', c => {
  return c.replace('body: state.isLoading', 
`body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          await ref.read(ownerDashboardControllerProvider.notifier).refresh();
        },
        child: state.isLoading`).replace('), // Expanded\n        ],\n      ),', '), // Expanded\n        ],\n      ),\n      )');
});

// 5. AdminOverview
updateFile('admin/presentation/screens/admin_overview_screen.dart', c => {
  return c.replace('body: state.when(', 
`body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(adminOverviewProvider);
          await Future.delayed(const Duration(milliseconds: 100));
        },
        child: state.when(`).replace('loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n    );', 'loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n      ),\n    );');
});

// 6. AdminSettings
updateFile('admin/presentation/screens/admin_settings_screen.dart', c => {
  return c.replace('body: settingsAsync.when(', 
`body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(adminSettingsProvider);
          ref.invalidate(adminCategoriesProvider);
          await Future.delayed(const Duration(milliseconds: 100));
        },
        child: settingsAsync.when(`).replace('loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n    );', 'loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n      ),\n    );');
});

// 7. AdminListings
updateFile('admin/presentation/screens/admin_listings_screen.dart', c => {
  return c.replace('body: state.when(', 
`body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(adminListingsProvider);
          await Future.delayed(const Duration(milliseconds: 100));
        },
        child: state.when(`).replace('loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n    );', 'loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n      ),\n    );');
});

// 8. AdminUsers
updateFile('admin/presentation/screens/admin_users_screen.dart', c => {
  return c.replace('body: state.when(', 
`body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(adminUsersProvider);
          await Future.delayed(const Duration(milliseconds: 100));
        },
        child: state.when(`).replace('loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n    );', 'loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n      ),\n    );');
});

// 9. AdminReviews
updateFile('admin/presentation/screens/admin_reviews_screen.dart', c => {
  return c.replace('body: state.when(', 
`body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(adminReviewsProvider);
          await Future.delayed(const Duration(milliseconds: 100));
        },
        child: state.when(`).replace('loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n    );', 'loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),\n      ),\n    );');
});
