import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/owner_subscriptions_controller.dart';
import '../../domain/entities/subscription_entity.dart';
import '../../../../core/utils/snackbar_utils.dart';

class OwnerSubscriptionsScreen extends ConsumerStatefulWidget {
  const OwnerSubscriptionsScreen({super.key});

  @override
  ConsumerState<OwnerSubscriptionsScreen> createState() => _OwnerSubscriptionsScreenState();
}

class _OwnerSubscriptionsScreenState extends ConsumerState<OwnerSubscriptionsScreen> {
  final _verifyController = TextEditingController();

  @override
  void dispose() {
    _verifyController.dispose();
    super.dispose();
  }

  void _verifyAccessCode() async {
    final code = _verifyController.text.trim();
    if (code.isEmpty) return;

    final controller = ref.read(ownerSubscriptionsControllerProvider.notifier);
    final result = await controller.verifyAccessCode(code);

    if (mounted && result != null) {
      if (result['valid'] == true) {
        final sub = result['subscription'];
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.cardBg,
            title: const Text('كود صحيح', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الاسم: ${sub['memberName']}', style: const TextStyle(color: Colors.white)),
                Text('الباقة: ${sub['packageName']?['ar'] ?? sub['packageName']?['en']}', style: const TextStyle(color: Colors.white)),
                Text('الحالة: ${sub['status']}', style: const TextStyle(color: Colors.white)),
                if (sub['validUntil'] != null)
                  Text('صالح حتى: ${DateFormat('yyyy-MM-dd').format(DateTime.parse(sub['validUntil']))}', style: const TextStyle(color: Colors.white)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('حسناً', style: TextStyle(color: AppColors.brand)),
              ),
            ],
          ),
        );
      } else {
        SnackbarUtils.showError(context, 'الكود غير صالح: ${result['reason']}');
      }
    }
  }

  void _activateSubscription(String subscriptionId) async {
    final success = await ref.read(ownerSubscriptionsControllerProvider.notifier).activateSubscription(subscriptionId);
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
      final success = await ref.read(ownerSubscriptionsControllerProvider.notifier).rejectSubscription(subscriptionId);
      if (mounted && success) {
        SnackbarUtils.showSuccess(context, 'تم رفض الطلب بنجاح');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ownerSubscriptionsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الاشتراكات والتحقق'),
        centerTitle: true,
      ),
      body: state.isLoading && state.pendingSubscriptions.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.read(ownerSubscriptionsControllerProvider.notifier).fetchPendingSubscriptions(),
              child: ListView(
                padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 100.0),
                children: [
                  // Verification Section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'التحقق من كود الدخول',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _verifyController,
                                style: const TextStyle(color: Colors.white),
                                decoration: InputDecoration(
                                  hintText: 'أدخل كود الدخول (مثال: MUD-ABCD)',
                                  hintStyle: const TextStyle(color: AppColors.textMuted),
                                  filled: true,
                                  fillColor: Colors.black.withOpacity(0.3),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _verifyAccessCode,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.brand,
                                foregroundColor: AppColors.pageBg,
                                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('تحقق'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Pending Subscriptions
                  const Text(
                    'طلبات الاشتراك المعلقة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  
                  if (state.pendingSubscriptions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(
                        child: Text('لا توجد طلبات معلقة', style: TextStyle(color: AppColors.textMuted)),
                      ),
                    )
                  else
                    ...state.pendingSubscriptions.map((sub) => _buildPendingCard(sub)),
                ],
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
                  child: const Text('رفض الطلب'),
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
                  child: const Text('تأكيد وتفعيل'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
