import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/admin_providers.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../../../../core/utils/snackbar_utils.dart';
import 'package:dio/dio.dart';

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(adminUsersProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('admin.users'), style: const TextStyle(color: Colors.white)),
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              onChanged: (val) {
                ref.read(adminUsersProvider.notifier).search(val);
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: tr('common.search'),
                hintStyle: TextStyle(color: AppColors.textMuted),
                prefixIcon: const Icon(Icons.search, color: Colors.amber),
                filled: true,
                fillColor: AppColors.pageBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: usersAsync.when(
        data: (data) {
          final usersList = data['users'] as List;
          if (usersList.isEmpty) {
            return Center(
              child: Text(
                tr('common.noResults'),
                style: TextStyle(color: AppColors.textMuted),
              ),
            );
          }

          return RefreshIndicator(
            color: Colors.amber,
            onRefresh: () async {
              ref.invalidate(adminUsersProvider);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: usersList.length + 1, // +1 for loading indicator
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == usersList.length) {
                  final totalPages = data['totalPages'] ?? 1;
                  final currentPage = data['currentPage'] ?? 1;
                  if (currentPage < totalPages) {
                    ref.read(adminUsersProvider.notifier).loadMore();
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(color: Colors.amber),
                      ),
                    );
                  }
                  return const SizedBox(height: 100);
                }

                final userRow = AdminUserModel.fromJson(usersList[index]);
                return _buildUserCard(context, ref, userRow);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),
        error: (e, st) => Center(
          child: Text(tr('common.error'), style: const TextStyle(color: Colors.red)),
        ),
      ),
    );
  }

  Widget _buildUserCard(BuildContext context, WidgetRef ref, AdminUserModel user) {
    return Material(
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.white10),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.amber.withOpacity(0.2),
          child: Text(
            user.firstName.isNotEmpty ? user.firstName[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          '${user.firstName} ${user.lastName}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 4),
            Row(
              children: [
                _buildChip(user.role, user.role == 'admin' || user.role == 'super_admin' ? Colors.amber : Colors.blue),
                const SizedBox(width: 8),
                if (!user.isActive) _buildChip(tr('admin.banned'), Colors.red),
                if (user.isActive) _buildChip(tr('admin.active'), Colors.green),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.more_vert, color: Colors.white54),
        onTap: () {
          _showUserActionSheet(context, ref, user);
        },
      ),
    );
  }

  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showUserActionSheet(BuildContext context, WidgetRef ref, AdminUserModel user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Text(
                '${user.firstName} ${user.lastName}',
                style: AppTypography.textLg.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(
                  user.isActive ? Icons.block : Icons.check_circle,
                  color: user.isActive ? Colors.red : Colors.green,
                ),
                title: Text(
                  user.isActive ? tr('admin.deactivateUser') : tr('admin.activateUser'),
                  style: TextStyle(color: user.isActive ? Colors.red : Colors.green),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  try {
                    await ref.read(adminRepositoryProvider).patchUser(user.id, {'isActive': !user.isActive});
                    ref.invalidate(adminUsersProvider);
                  } catch (e) {
                    if (context.mounted) {
                      String errorMessage = e.toString();
                      if (e is DioException && e.response?.data != null) {
                        final data = e.response?.data;
                        if (data is Map<String, dynamic>) {
                          errorMessage = data['error']?['message'] ?? data['message'] ?? e.message ?? e.toString();
                        }
                      }
                      SnackbarUtils.showError(context, errorMessage);
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.admin_panel_settings, color: Colors.amber),
                title: Text(
                  user.role == 'admin' ? tr('admin.revokeAdmin') : tr('admin.makeAdmin'),
                  style: const TextStyle(color: Colors.amber),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  try {
                    await ref.read(adminRepositoryProvider).patchUser(
                          user.id,
                          {'role': user.role == 'admin' ? 'user' : 'admin'},
                        );
                    ref.invalidate(adminUsersProvider);
                  } catch (e) {
                    if (context.mounted) {
                      String errorMessage = e.toString();
                      if (e is DioException && e.response?.data != null) {
                        final data = e.response?.data;
                        if (data is Map<String, dynamic>) {
                          errorMessage = data['error']?['message'] ?? data['message'] ?? e.message ?? e.toString();
                        }
                      }
                      SnackbarUtils.showError(context, errorMessage);
                    }
                  }
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
