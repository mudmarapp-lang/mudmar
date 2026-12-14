import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../listings/domain/entities/listing_entity.dart';
import '../../../../core/providers/app_settings_provider.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../controllers/checkout_controller.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  final ListingEntity listing;

  const CheckoutScreen({super.key, required this.listing});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String? _selectedPackageId;
  String _paymentMethod = 'cash_on_arrival';
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.listing.packages.isNotEmpty) {
      _selectedPackageId = widget.listing.packages.first.id;
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_selectedPackageId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('checkout.selectPackageRequired'))),
      );
      return;
    }

    final success = await ref
        .read(checkoutControllerProvider.notifier)
        .createSubscription(
          listingSlug: widget.listing.slug ?? widget.listing.id,
          packageId: _selectedPackageId!,
          paymentMethod: _paymentMethod,
          notes: _notesController.text,
          whatsappNumber: widget.listing.whatsappNumber,
        );

    if (!mounted) return;

    if (success) {
      context.go('/booking/success');
    } else {
      final error = ref.read(checkoutControllerProvider).error;
      if (error != null) {
        SnackbarUtils.showError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(checkoutControllerProvider);
    final settingsAsync = ref.watch(appSettingsProvider);
    final settings = settingsAsync.valueOrNull;

    final isPaymentsEnabled = settings?.paymentsEnabled ?? true;
    final isCashEnabled = settings?.paymentMethods.cashOnArrival ?? true;
    final isWhatsappEnabled = settings?.paymentMethods.whatsapp ?? true;

    return Scaffold(
      appBar: AppBar(title: Text(tr('checkout.title')), centerTitle: true),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state.error != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        state.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),

                  if (!isPaymentsEnabled)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        tr('checkout.paymentsDisabledWarning'),
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                  Text(
                    tr('checkout.step1Title'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...widget.listing.packages.map(
                    (pkg) => _buildPackageCard(pkg),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    tr('checkout.step2Title'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isCashEnabled) ...[
                    _buildPaymentOption(
                      title: tr('checkout.cashOnArrivalTitle'),
                      subtitle: tr('checkout.cashOnArrivalSubtitle'),
                      value: 'cash_on_arrival',
                      icon: Icons.payments_outlined,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (isWhatsappEnabled) ...[
                    _buildPaymentOption(
                      title: tr('checkout.whatsappTitle'),
                      subtitle: tr('checkout.whatsappSubtitle'),
                      value: 'whatsapp',
                      icon: Icons.chat_outlined,
                    ),
                    const SizedBox(height: 24),
                  ],

                  Text(
                    tr('checkout.step3Title'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: tr('checkout.notesHint'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            onPressed: (state.isLoading || !isPaymentsEnabled) ? null : _submit,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              tr('checkout.confirmButton'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPackageCard(ListingPackage pkg) {
    final isSelected = _selectedPackageId == pkg.id;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPackageId = pkg.id;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brand.withOpacity(0.05)
              : AppColors.cardBg,
          border: Border.all(
            color: isSelected ? AppColors.brand : AppColors.cardBorder,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: pkg.id,
              groupValue: _selectedPackageId,
              onChanged: (val) {
                setState(() {
                  _selectedPackageId = val;
                });
              },
              activeColor: AppColors.brand,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pkg.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pkg.description,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${pkg.price} ${pkg.currency}',
                  style: TextStyle(
                    color: AppColors.brand,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  ' / ${tr('common.${pkg.duration}')}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String title,
    required String subtitle,
    required String value,
    required IconData icon,
  }) {
    final isSelected = _paymentMethod == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _paymentMethod = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brand.withOpacity(0.05)
              : AppColors.gray100,
          border: Border.all(
            color: isSelected ? AppColors.brand : AppColors.gray100,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: _paymentMethod,
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _paymentMethod = val;
                  });
                }
              },
              activeColor: AppColors.brand,
            ),
            Icon(
              icon,
              color: isSelected ? AppColors.brand : Colors.grey.shade600,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
