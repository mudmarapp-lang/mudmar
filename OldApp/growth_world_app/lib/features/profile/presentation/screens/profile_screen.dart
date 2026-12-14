import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:Mudmar_app/features/auth/presentation/controllers/auth_controller.dart';

import '../../../../core/di/auth_state_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/providers/app_mode_provider.dart';
import '../widgets/language_bottom_sheet.dart';
import '../widgets/notification_prefs_bottom_sheet.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final user = authState.user;
    final normalizedRole = (user?.role == 'gym_owner')
        ? 'owner'
        : (user?.role ?? '');

    if (authState.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.pageBg,
        body: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      );
    }

    if (user == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              tr('profile.notSignedIn'),
              style: AppTypography.textLg.copyWith(color: Colors.white),
            ),
            if (authState.error != null &&
                authState.error != 'No token found' &&
                authState.error != 'Logged out')
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  'Error: ${authState.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.pushNamed('login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.black,
              ),
              child: Text(tr('profile.loginToContinue')),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context, user, normalizedRole),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 24.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Role Specific Modules
                  if (normalizedRole == 'owner')
                    _buildOwnerSection(context, ref),
                  if (normalizedRole == 'admin' ||
                      normalizedRole == 'super_admin')
                    _buildAdminSection(context, ref),

                  // Standard Modules
                  _buildStandardSection(context),

                  const SizedBox(height: 32),
                  // Logout Button
                  _buildLogoutButton(context, ref),
                  const SizedBox(height: 32),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(
    BuildContext context,
    UserEntity user,
    String normalizedRole,
  ) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: AppColors.cardBg,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.brand.withOpacity(0.2), AppColors.pageBg],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipOval(
                  child: Container(
                    width: 80,
                    height: 80,
                    color: AppColors.brand,
                    child: user.avatar != null
                        ? Image.network(
                            user.avatar!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Center(
                                  child: Text(
                                    user.fullName.substring(0, 1).toUpperCase(),
                                    style: AppTypography.text3xl.copyWith(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                          )
                        : Center(
                            child: Text(
                              user.fullName.substring(0, 1).toUpperCase(),
                              style: AppTypography.text3xl.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  user.fullName,
                  style: AppTypography.text2xl.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: AppTypography.textSm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brand.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.brand.withOpacity(0.3)),
                  ),
                  child: Text(
                    tr('profile.role_$normalizedRole'),
                    style: AppTypography.textXs.copyWith(
                      color: AppColors.brand,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
          child: Text(
            title,
            style: AppTypography.textSm.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24.0),
          child: Material(
            color: AppColors.cardBg,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.white.withOpacity(0.05)),
            ),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    bool isDestructive = false,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDestructive
              ? AppColors.danger.withOpacity(0.1)
              : AppColors.brand.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: isDestructive ? AppColors.danger : AppColors.brand,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: AppTypography.textBase.copyWith(
          color: isDestructive ? AppColors.danger : Colors.white,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: AppTypography.textXs.copyWith(color: AppColors.textMuted),
            )
          : null,
      trailing: Icon(
        Icons.chevron_right,
        color: AppColors.textMuted.withOpacity(0.5),
        size: 20,
      ),
      onTap: onTap,
    );
  }

  Widget _buildOwnerSection(BuildContext context, WidgetRef ref) {
    final appMode = ref.watch(appModeProvider);
    final isOwnerMode = appMode == AppMode.owner;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Material(
        color: isOwnerMode
            ? AppColors.cardBg
            : AppColors.brand.withOpacity(0.1),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isOwnerMode
                ? Colors.white.withOpacity(0.05)
                : AppColors.brand.withOpacity(0.3),
          ),
        ),
        child: InkWell(
          onTap: () {
            if (isOwnerMode) {
              ref.read(appModeProvider.notifier).switchToUser();
              context.go('/');
            } else {
              ref.read(appModeProvider.notifier).switchToOwner();
              context.go('/owner');
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isOwnerMode ? Colors.white10 : AppColors.brand,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isOwnerMode ? Icons.person_outline : Icons.store_outlined,
                    color: isOwnerMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOwnerMode
                            ? tr('owner.switchToMember')
                            : tr('owner.switchToOwner'),
                        style: AppTypography.textLg.copyWith(
                          color: isOwnerMode ? Colors.white : AppColors.brand,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isOwnerMode
                            ? tr('owner.switchToMemberDesc')
                            : tr('owner.switchToOwnerDesc'),
                        style: AppTypography.textSm.copyWith(
                          color: isOwnerMode
                              ? AppColors.textMuted
                              : AppColors.brand.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.swap_horiz,
                  color: isOwnerMode ? AppColors.textMuted : AppColors.brand,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdminSection(BuildContext context, WidgetRef ref) {
    final appMode = ref.watch(appModeProvider);
    final isAdminMode = appMode == AppMode.admin;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Material(
        color: isAdminMode ? AppColors.cardBg : Colors.amber.withOpacity(0.1),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isAdminMode
                ? Colors.white.withOpacity(0.05)
                : Colors.amber.withOpacity(0.3),
          ),
        ),
        child: InkWell(
          onTap: () {
            if (isAdminMode) {
              ref.read(appModeProvider.notifier).switchToUser();
              context.go('/');
            } else {
              ref.read(appModeProvider.notifier).switchToAdmin();
              context.go('/admin');
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isAdminMode ? Colors.white10 : Colors.amber,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isAdminMode
                        ? Icons.person_outline
                        : Icons.workspace_premium, // Crown-like icon
                    color: isAdminMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAdminMode
                            ? tr('admin.switchToMember')
                            : tr('admin.switchToAdmin'),
                        style: AppTypography.textLg.copyWith(
                          color: isAdminMode ? Colors.white : Colors.amber,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAdminMode
                            ? tr('admin.switchToMemberDesc')
                            : tr('admin.switchToAdminDesc'),
                        style: AppTypography.textSm.copyWith(
                          color: isAdminMode
                              ? AppColors.textMuted
                              : Colors.amber.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.swap_horiz,
                  color: isAdminMode ? AppColors.textMuted : Colors.amber,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStandardSection(BuildContext context) {
    return _buildSection(
      title: tr('profile.accountSettings'),
      children: [
        _buildListTile(
          icon: Icons.person_outline,
          title: tr('profile.myInfo'),
          onTap: () {
            context.pushNamed('edit-profile');
          },
        ),
        const Divider(height: 1, color: Colors.white10),
        _buildListTile(
          icon: Icons.favorite_outline,
          title: tr('profile.myFavorites'),
          onTap: () {
            context.pushNamed('favorites');
          },
        ),
        const Divider(height: 1, color: Colors.white10),

        _buildListTile(
          icon: Icons.notifications_outlined,
          title: tr('profile.notificationPrefs'),
          onTap: () {
            NotificationPrefsBottomSheet.show(context);
          },
        ),
        const Divider(height: 1, color: Colors.white10),
        _buildListTile(
          icon: Icons.language_outlined,
          title: tr('profile.language'),
          onTap: () {
            LanguageBottomSheet.show(context);
          },
        ),
        const Divider(height: 1, color: Colors.white10),
        _buildListTile(
          icon: Icons.security_outlined,
          title: tr('profile.security'),
          subtitle: tr('profile.securityDesc'),
          onTap: () {
            context.pushNamed('security');
          },
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context, WidgetRef ref) {
    return ElevatedButton(
      onPressed: () async {
        await ref.read(authControllerProvider.notifier).logout();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.danger.withOpacity(0.1),
        foregroundColor: AppColors.danger,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.danger.withOpacity(0.3)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.logout),
          const SizedBox(width: 8),
          Text(
            tr('profile.logout'),
            style: AppTypography.textBase.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
