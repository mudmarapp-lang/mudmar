import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../discovery/domain/venue.dart';
import '../discovery/domain/place_details.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import '../profile/profile_controller.dart';
import 'membership.dart';
import 'membership_widgets.dart';

class MembershipCheckout {
  const MembershipCheckout(this.place, this.package);
  final Venue place;
  final PlacePackage package;
}

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, required this.selection});
  final MembershipCheckout selection;
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final notes = TextEditingController();
  late final keyValue = List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  String method = 'whatsapp';
  bool busy = false;
  String? error;
  Map<String, dynamic>? submittedBody;
  @override
  void initState() {
    super.initState();
    if (widget.selection.place.whatsapp.isEmpty) method = 'pay_on_arrival';
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    final selection = widget.selection;
    submittedBody ??= {
      'type': 'package',
      'package_id': int.parse(selection.package.id),
      'confirmation_method': method,
      'notes': notes.text.trim(),
      'idempotency_key': keyValue,
    };
    try {
      final data = await ref
          .read(profileApiProvider)
          .request('bookings', method: 'POST', body: submittedBody);
      ref.invalidate(profileProvider);
      if (!mounted) return;
      final booking = Membership({
        ...data,
        'place': {
          'name': selection.place.name,
          'whatsapp': selection.place.whatsapp,
          'cover_image': {'url': selection.place.image},
        },
      });
      context.replace('/memberships/${booking.id}/submitted', extra: booking);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.selection.place, package = widget.selection.package;
    final locked = submittedBody != null;
    return MembershipPage(
      title: 'تأكيد الاشتراك',
      subtitle: 'راجع الباقة وطريقة تأكيد طلبك',
      footer: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DetailText(
                      'الإجمالي',
                      size: 11,
                      color: AppColors.muted,
                    ),
                    DetailText(
                      package.priceLabel,
                      size: 23,
                      bold: true,
                      color: AppColors.brand,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: MembershipAction(
                  busy ? 'جارٍ الإرسال…' : 'إرسال الطلب',
                  onTap: busy ? null : submit,
                ),
              ),
            ],
          ),
        ),
      ),
      children: [
        MembershipSummary(
          name: p.name,
          detail: package.name,
          meta: membershipDuration(package.days),
          photo: p.image,
        ),
        MembershipBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(child: DetailText(package.name, bold: true)),
                  DetailText(
                    package.priceLabel,
                    size: 19,
                    bold: true,
                    color: AppColors.brand,
                  ),
                ],
              ),
              DetailText(
                'مدة الاشتراك: ${membershipDuration(package.days)}',
                size: 12,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
        const DetailText('طريقة التأكيد', size: 17, bold: true),
        for (final option in ['whatsapp', 'pay_on_arrival'])
          Padding(
            padding: const EdgeInsets.only(bottom: 0),
            child: Semantics(
              selected: method == option,
              button: true,
              child: Material(
                color: method == option ? AppColors.soft : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: method == option ? AppColors.brand : AppColors.line,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: locked || (option == 'whatsapp' && p.whatsapp.isEmpty)
                      ? null
                      : () => setState(() => method = option),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              DetailText(
                                option == 'whatsapp'
                                    ? 'عبر واتساب'
                                    : 'الدفع عند الوصول',
                                bold: true,
                                size: 15,
                              ),
                              DetailText(
                                option == 'whatsapp'
                                    ? p.whatsapp.isEmpty
                                          ? 'واتساب غير متاح لهذا المكان'
                                          : 'تواصل مع المكان لإتمام تأكيد الطلب'
                                    : 'أكمل الدفع في المكان بعد تأكيد طلبك',
                                size: 11,
                                color: AppColors.muted,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Stack(
                            children: [
                              MembershipIcon(
                                method == option ? '2b136' : 'a628c',
                                size: 24,
                              ),
                              if (method == option)
                                const Center(
                                  child: MembershipIcon('c7403', size: 12),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        MembershipBox(
          padding: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DetailText(
                'ملاحظات · اختياري',
                size: 12,
                color: AppColors.muted,
              ),
              Semantics(
                label: 'ملاحظات · اختياري',
                child: TextField(
                  controller: notes,
                  enabled: !locked,
                  maxLength: 2000,
                  minLines: 1,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 15),
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintText: 'أضف أي تفاصيل تود مشاركتها',
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
        ),
        const MembershipNotice(
          'طلبك يحتاج تأكيد المكان',
          'إرسال الطلب لا يفعّل الاشتراك ولا يؤكد استلام الدفع. تبدأ العضوية بعد التفعيل.',
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              '$error\nيمكنك إعادة إرسال الطلب نفسه بأمان.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
