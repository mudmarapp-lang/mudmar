import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../discovery/domain/place_details.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import '../profile/profile_controller.dart';
import 'membership.dart';
import 'membership_screens.dart';
import 'membership_widgets.dart';

class SlotCheckout {
  const SlotCheckout(this.place, this.resource, this.slot);
  final Venue place;
  final PlaceResource resource;
  final PlaceSlot slot;
}

class SlotCheckoutScreen extends ConsumerStatefulWidget {
  const SlotCheckoutScreen({super.key, required this.selection});
  final SlotCheckout selection;
  @override
  ConsumerState<SlotCheckoutScreen> createState() => _SlotCheckoutScreenState();
}

class _SlotCheckoutScreenState extends ConsumerState<SlotCheckoutScreen> {
  final notes = TextEditingController();
  late final keyValue = List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  Map<String, dynamic>? body;
  String? bookingId;
  int? serverPrice;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final selection = widget.selection;
    body ??= {
      'type': 'slot',
      'resource_id': int.parse(selection.resource.id),
      'starts_at': selection.slot.start.toUtc().toIso8601String(),
      'duration_minutes': selection.slot.end
          .difference(selection.slot.start)
          .inMinutes,
      'idempotency_key': keyValue,
      'notes': notes.text.trim(),
    };
    try {
      final api = ref.read(profileApiProvider);
      if (bookingId == null) {
        final reserved = await api.request(
          'bookings',
          method: 'POST',
          body: body,
        );
        bookingId = '${reserved['id']}';
        serverPrice = reserved['total_riyal'] as int;
      }
      if (!mounted) return;
      // The server's quote is authoritative. A changed quote needs review.
      if (serverPrice != selection.slot.price) {
        throw const FormatException(
          'تغيّر سعر الفترة. ارجع لاختيار الموعد مجددًا قبل التأكيد.',
        );
      }
      await api.request('bookings/$bookingId/confirm', method: 'POST');
      ref.invalidate(profileProvider);
      ref.invalidate(membershipProvider(bookingId!));
      if (mounted) context.replace('/memberships/$bookingId');
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is FormatException ? e.message : '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    final slot = selection.slot;
    final duration = slot.end.difference(slot.start).inMinutes;
    final price = '${arabicNumber(serverPrice ?? slot.price)} ر.س';
    return MembershipPage(
      title: 'تأكيد الحجز',
      subtitle: 'راجع المكان والتاريخ والوقت قبل التأكيد',
      footer: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DetailText(
                      'الإجمالي',
                      size: 11,
                      color: AppColors.muted,
                    ),
                    DetailText(
                      price,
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
                  busy ? 'جارٍ التأكيد…' : 'تأكيد الحجز',
                  onTap:
                      busy || (serverPrice != null && serverPrice != slot.price)
                      ? null
                      : submit,
                ),
              ),
            ],
          ),
        ),
      ),
      children: [
        MembershipSummary(
          name: selection.place.name,
          detail: selection.resource.name,
          meta: '${arabicNumber(duration)} دقيقة',
          photo: selection.place.image,
        ),
        MembershipBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const DetailText('موعد الحجز', size: 17, bold: true),
              DetailText(membershipDate(slot.start), bold: true),
              DetailText(
                '${membershipTime(slot.start)} — ${membershipTime(slot.end)}',
                size: 19,
                bold: true,
                color: AppColors.brand,
              ),
              DetailText(
                'المدة: ${arabicNumber(duration)} دقيقة',
                size: 12,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
        const MembershipNotice(
          'الدفع عند الوصول',
          'يُؤكد الحجز بعد التحقق من توفر الفترة. يُدفع المبلغ عند الوصول إلى المكان.',
        ),
        TextField(
          controller: notes,
          enabled: body == null,
          maxLength: 2000,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'ملاحظات · اختياري',
            hintText: 'أضف أي تفاصيل تود مشاركتها',
          ),
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (error != null)
          TextButton(
            onPressed: busy ? null : () => context.pop(),
            child: const Text('العودة لاختيار موعد آخر'),
          ),
      ],
    );
  }
}
