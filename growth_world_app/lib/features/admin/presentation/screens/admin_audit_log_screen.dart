import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/admin_providers.dart';
import '../../data/models/admin_models.dart';

class AdminAuditLogScreen extends ConsumerWidget {
  const AdminAuditLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auditAsync = ref.watch(adminAuditProvider);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('admin.auditLog'), style: const TextStyle(color: Colors.white)),
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: auditAsync.when(
        data: (data) {
          final logs = (data['entries'] as List?) ?? [];
          if (logs.isEmpty) {
            return Center(
              child: Text(tr('common.noResults'), style: TextStyle(color: AppColors.textMuted)),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminAuditProvider);
            },
            color: Colors.amber,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final auditData = AdminAuditRow.fromJson(logs[index]);
                return _buildAuditCard(context, auditData);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Colors.amber)),
        error: (e, st) => Center(child: Text(tr('common.error'), style: const TextStyle(color: Colors.red))),
      ),
    );
  }

  Widget _buildAuditCard(BuildContext context, AdminAuditRow row) {
    return Material(
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.white10),
      ),
      child: ListTile(
        title: Text(
          '${row.action} - ${row.targetType}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Actor: ${row.actorId}\nTarget: ${row.targetId}',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('yyyy-MM-dd HH:mm').format(row.createdAt),
              style: const TextStyle(color: Colors.white54, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
