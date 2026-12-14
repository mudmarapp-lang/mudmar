import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../providers/admin_providers.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../../../../core/providers/app_settings_provider.dart';

class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(adminSettingsProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(
          tr('admin.settings'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.cardBg,
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: AppColors.brand,
        backgroundColor: AppColors.cardBg,
        onRefresh: () async {
          ref.invalidate(adminSettingsProvider);
          ref.invalidate(adminCategoriesProvider);
          await Future.delayed(const Duration(milliseconds: 100));
        },
        child: settingsAsync.when(
          data: (settings) => SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('admin.siteSettings'),
                  style: AppTypography.textLg.copyWith(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSiteSettingsCard(context, ref, settings),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr('admin.categories'),
                      style: AppTypography.textLg.copyWith(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        _showCategorySheet(context, ref);
                      },
                      icon: const Icon(Icons.add, color: Colors.amber),
                      label: Text(
                        tr('common.add'),
                        style: const TextStyle(color: Colors.amber),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                _CategoriesList(),
                const SizedBox(height: 16),

                Text(
                  tr('admin.auditLog'),
                  style: AppTypography.textLg.copyWith(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildAuditLogLink(context),
                const SizedBox(height: 100),
              ],
            ),
          ),
          loading: () => const Center(
            child: CircularProgressIndicator(color: Colors.amber),
          ),
          error: (e, st) => Center(
            child: Text(
              tr('common.error'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSiteSettingsCard(
    BuildContext context,
    WidgetRef ref,
    AdminSettingsModel settings,
  ) {
    return Material(
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white10),
      ),
      child: Column(
        children: [
          SwitchListTile(
            activeColor: Colors.amber,
            title: Text(
              tr('admin.maintenanceMode'),
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              tr('admin.maintenanceModeDesc'),
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            value: settings.maintenanceMode,
            onChanged: (val) async {
              try {
                await ref.read(adminRepositoryProvider).patchSettings({
                  'maintenanceMode': val,
                });
                ref.invalidate(adminSettingsProvider);
                ref.invalidate(appSettingsProvider);
              } catch (_) {}
            },
          ),
          const Divider(height: 1, color: Colors.white10),
          SwitchListTile(
            activeColor: Colors.amber,
            title: Text(
              tr('admin.allowRegistration'),
              style: const TextStyle(color: Colors.white),
            ),
            value: settings.allowRegistration,
            onChanged: (val) async {
              try {
                await ref.read(adminRepositoryProvider).patchSettings({
                  'allowRegistration': val,
                });
                ref.invalidate(adminSettingsProvider);
                ref.invalidate(appSettingsProvider);
              } catch (_) {}
            },
          ),
          const Divider(height: 1, color: Colors.white10),
          SwitchListTile(
            activeColor: Colors.amber,
            title: Text(
              tr('admin.reviewsRequireModeration'),
              style: const TextStyle(color: Colors.white),
            ),
            value: settings.reviewsRequireModeration,
            onChanged: (val) async {
              try {
                await ref.read(adminRepositoryProvider).patchSettings({
                  'reviewsRequireModeration': val,
                });
                ref.invalidate(adminSettingsProvider);
                ref.invalidate(appSettingsProvider);
              } catch (_) {}
            },
          ),
          const Divider(height: 1, color: Colors.white10),
          SwitchListTile(
            activeColor: Colors.amber,
            title: const Text(
              'تفعيل الدفع والاشتراكات',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              'السماح للمستخدمين بالاشتراك في الباقات',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            value: settings.paymentsEnabled,
            onChanged: (val) async {
              try {
                final payload = <String, dynamic>{'paymentsEnabled': val};
                
                if (val && !settings.cashOnArrivalEnabled && !settings.whatsappEnabled && !settings.onlineEnabled) {
                  payload['paymentMethods'] = {
                    'cashOnArrival': true,
                    'whatsapp': false,
                    'online': false,
                  };
                }

                await ref.read(adminRepositoryProvider).patchSettings(payload);
                ref.invalidate(adminSettingsProvider);
                ref.invalidate(appSettingsProvider);
              } catch (_) {}
            },
          ),
          const Divider(height: 1, color: Colors.white10),
          SwitchListTile(
            activeColor: Colors.amber,
            title: const Text(
              'الدفع عند الوصول',
              style: TextStyle(color: Colors.white),
            ),
            value: settings.cashOnArrivalEnabled,
            onChanged: (val) async {
              try {
                final anyMethodEnabled = val || settings.whatsappEnabled || settings.onlineEnabled;
                await ref.read(adminRepositoryProvider).patchSettings({
                  'paymentMethods': {
                    'cashOnArrival': val,
                    'whatsapp': settings.whatsappEnabled,
                    'online': settings.onlineEnabled,
                  },
                  'paymentsEnabled': anyMethodEnabled,
                });
                ref.invalidate(adminSettingsProvider);
                ref.invalidate(appSettingsProvider);
              } catch (_) {}
            },
          ),
          const Divider(height: 1, color: Colors.white10),
          SwitchListTile(
            activeColor: Colors.amber,
            title: const Text(
              'التواصل عبر واتساب للحجز',
              style: TextStyle(color: Colors.white),
            ),
            value: settings.whatsappEnabled,
            onChanged: (val) async {
              try {
                final anyMethodEnabled = settings.cashOnArrivalEnabled || val || settings.onlineEnabled;
                await ref.read(adminRepositoryProvider).patchSettings({
                  'paymentMethods': {
                    'cashOnArrival': settings.cashOnArrivalEnabled,
                    'whatsapp': val,
                    'online': settings.onlineEnabled,
                  },
                  'paymentsEnabled': anyMethodEnabled,
                });
                ref.invalidate(adminSettingsProvider);
                ref.invalidate(appSettingsProvider);
              } catch (_) {}
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAuditLogLink(BuildContext context) {
    return Material(
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white10),
      ),
      child: ListTile(
        leading: const Icon(Icons.history, color: Colors.white),
        title: Text(
          tr('admin.viewAuditLog'),
          style: const TextStyle(color: Colors.white),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white54),
        onTap: () {
          context.push('/admin/audit');
        },
      ),
    );
  }
}

class _CategoriesList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(adminCategoriesProvider);

    return categoriesAsync.when(
      data: (categories) {
        if (categories.isEmpty) {
          return Center(
            child: Text(
              tr('common.noResults'),
              style: TextStyle(color: AppColors.textMuted),
            ),
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final cat = categories[index];
            return Material(
              color: AppColors.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Colors.white10),
              ),
              child: ListTile(
                leading: const Icon(Icons.category, color: Colors.amber),
                title: Text(
                  context.locale.languageCode == 'ar' ? cat.nameAr : cat.nameEn,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  '${cat.listingCount} ${tr('admin.listings')}',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () {
                        _showCategorySheet(context, ref, category: cat);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        _deleteCategory(context, ref, cat);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () =>
          const Center(child: CircularProgressIndicator(color: Colors.amber)),
      error: (e, st) => Center(
        child: Text(
          tr('common.error'),
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }

  void _deleteCategory(
    BuildContext context,
    WidgetRef ref,
    AdminCategoryRow category,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: Text(
          tr('common.confirm'),
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          tr('admin.deleteCategoryConfirm'),
          style: TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('common.cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref
                    .read(adminRepositoryProvider)
                    .deleteCategory(category.id);
                ref.invalidate(adminCategoriesProvider);
              } catch (_) {}
            },
            child: Text(
              tr('common.delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

void _showCategorySheet(
  BuildContext context,
  WidgetRef ref, {
  AdminCategoryRow? category,
}) {
  final nameArCtrl = TextEditingController(text: category?.nameAr ?? '');
  final nameEnCtrl = TextEditingController(text: category?.nameEn ?? '');
  final slugCtrl = TextEditingController(text: category?.slug ?? '');

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.cardBg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                category == null ? tr('common.add') : tr('common.edit'),
                style: AppTypography.textLg.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameArCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Name (Arabic)',
                  labelStyle: TextStyle(color: AppColors.textMuted),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameEnCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Name (English)',
                  labelStyle: TextStyle(color: AppColors.textMuted),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: slugCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Slug',
                  labelStyle: TextStyle(color: AppColors.textMuted),
                  helperText:
                      'الاسم المستخدم في الرابط (بدون مسافات، استخدم "-"). اتركها فارغة لتتولد تلقائياً من الاسم الإنجليزي.',
                  helperMaxLines: 2,
                  helperStyle: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  String generatedSlug = nameEnCtrl.text
                      .toLowerCase()
                      .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
                  if (generatedSlug.startsWith('-')) {
                    generatedSlug = generatedSlug.substring(1);
                  }
                  if (generatedSlug.endsWith('-')) {
                    generatedSlug = generatedSlug.substring(
                      0,
                      generatedSlug.length - 1,
                    );
                  }

                  final slug = slugCtrl.text.isEmpty
                      ? generatedSlug
                      : slugCtrl.text;

                  final data = {
                    'name': {'ar': nameArCtrl.text, 'en': nameEnCtrl.text},
                    'slug': slug,
                  };
                  try {
                    if (category == null) {
                      await ref
                          .read(adminRepositoryProvider)
                          .createCategory(data);
                    } else {
                      await ref
                          .read(adminRepositoryProvider)
                          .updateCategory(category.id, data);
                    }
                    ref.invalidate(adminCategoriesProvider);
                    if (context.mounted) {
                      Navigator.pop(context);
                      SnackbarUtils.showSuccess(
                        context,
                        tr('common.success'),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      String errorMsg = e.toString();
                      if (e is DioException && e.response?.data != null) {
                        final data = e.response!.data;
                        if (data is Map && data['error'] != null) {
                          final err = data['error'];
                          errorMsg = err['message'] ?? errorMsg;
                          if (err['details'] != null) {
                            if (err['details'] is List) {
                              errorMsg +=
                                  '\n' +
                                  (err['details'] as List)
                                      .map((d) => d.toString())
                                      .join('\n');
                            } else {
                              errorMsg += '\n${err['details']}';
                            }
                          }
                        }
                      }
                      SnackbarUtils.showError(
                        context,
                        errorMsg,
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                child: Text(
                  tr('common.save'),
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    },
  );
}
