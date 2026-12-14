import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../features/subscriptions/domain/entities/subscription_entity.dart';
import '../controllers/admin_subscriptions_controller.dart';

class AdminSubscriptionsScreen extends ConsumerStatefulWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  ConsumerState<AdminSubscriptionsScreen> createState() => _AdminSubscriptionsScreenState();
}

class _AdminSubscriptionsScreenState extends ConsumerState<AdminSubscriptionsScreen> {
  void _activateSubscription(String subscriptionId) async {
    final success = await ref.read(adminSubscriptionsControllerProvider.notifier).activateSubscription(subscriptionId);
    if (mounted && success) {
      SnackbarUtils.showSuccess(context, 'تم تفعيل الاشتراك بنجاح');
    }
  }

  void _rejectSubscription(String subscriptionId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: const Text('تأكيد الرفض', style: TextStyle(color: Colors.white)),
        content: const Text('هل أنت متأكد أنك تريد رفض هذا الطلب وإلغاءه؟', style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('تراجع', style: TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، رفض الطلب', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final success = await ref.read(adminSubscriptionsControllerProvider.notifier).rejectSubscription(subscriptionId);
      if (mounted && success) {
        SnackbarUtils.showSuccess(context, 'تم رفض الطلب بنجاح');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminSubscriptionsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة طلبات الاشتراك'),
        centerTitle: true,
      ),
      body: state.isLoading && state.pendingSubscriptions.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.read(adminSubscriptionsControllerProvider.notifier).fetchPendingSubscriptions(),
              child: ListView.builder(
                padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 100.0),
                itemCount: state.pendingSubscriptions.isEmpty ? 3 : state.pendingSubscriptions.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return const Text(
                      'طلبات الدفع المعلقة',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    );
                  }
                  if (index == 1) {
                    return const SizedBox(height: 12);
                  }

                  if (state.pendingSubscriptions.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(
                        child: Text('لا توجد طلبات معلقة حالياً', style: TextStyle(color: AppColors.textMuted)),
                      ),
                    );
                  }

                  final sub = state.pendingSubscriptions[index - 2];
                  return _buildPendingCard(sub);
                },
              ),
            ),
    );
  }

  Widget _buildPendingCard(SubscriptionEntity sub) {
    final packageName = sub.packageSnapshot['name']['ar'] ?? sub.packageSnapshot['name']['en'] ?? 'باقة';
    final listingName = sub.listingSnapshot['name']?['ar'] ?? sub.listingSnapshot['name']?['en'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  listingName,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('معلق', style: TextStyle(color: Colors.orange, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'الباقة: $packageName',
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'طريقة الدفع: ${sub.paymentMethod == 'whatsapp' ? 'واتساب' : 'عند الوصول'}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
              Text(
                '${sub.amount} ${sub.currency}',
                style: const TextStyle(color: AppColors.brand, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          if (sub.notes != null && sub.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'ملاحظات: ${sub.notes}',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _rejectSubscription(sub.id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.withOpacity(0.1),
                    foregroundColor: Colors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                  child: const Text('رفض'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => _activateSubscription(sub.id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('قبول وتفعيل'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
