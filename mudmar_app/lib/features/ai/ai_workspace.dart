import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/localization.dart';
import '../auth/auth_controller.dart';
import '../profile/profile_controller.dart';
import '../discovery/domain/place_details.dart';
import '../discovery/presentation/place_support_screens.dart';
import '../discovery/presentation/discovery_controller.dart';
import '../discovery/presentation/place_screen.dart';
import '../memberships/membership.dart';
import '../memberships/membership_screens.dart';
import '../memberships/slot_checkout_screen.dart';
import '../memberships/checkout_screen.dart';
import 'ai_assistant.dart';

String newThread() {
  final random = Random.secure();
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replaceAllMapped(
    RegExp('[xy]'),
    (m) => (m[0] == 'y' ? 8 + random.nextInt(4) : random.nextInt(16))
        .toRadixString(16),
  );
}

final aiMemoryProvider = FutureProvider.autoDispose<String?>((ref) async {
  if (ref.watch(authProvider).value == null) return null;
  return (await ref
          .watch(profileApiProvider)
          .request('ai/memory'))['preferences']
      as String?;
}, retry: (_, _) => null);

String _copy(BuildContext context, String ar, String en) =>
    context.l10n.localeName.startsWith('ar') ? ar : en;

Future<bool> confirmAi(
  BuildContext context,
  String title,
  String details,
  String action,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(details),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.l10n.back),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

Future<void> editMemory(BuildContext context, WidgetRef ref) async {
  final owner = ref.read(authProvider).value?.token;
  try {
    final old = await ref.read(aiMemoryProvider.future);
    if (!context.mounted || owner != ref.read(authProvider).value?.token) {
      return;
    }
    var draft = old ?? '';
    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(_copy(ctx, 'ذاكرة المساعد', 'Assistant memory')),
        content: Column(
          children: [
            Text(
              _copy(
                ctx,
                'اختياري. اكتب تفضيلاتك لتُرسل مع طلباتك القادمة. تقدر تعدّلها أو تمسحها في أي وقت.',
                'Optional. These preferences accompany future assistant requests. Edit or erase them anytime.',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              initialValue: draft,
              maxLength: 500,
              minLines: 3,
              maxLines: 6,
              onChanged: (v) => draft = v,
              decoration: InputDecoration(
                hintText: _copy(
                  ctx,
                  'أفضل البادل الداخلي مساءً',
                  'I prefer indoor padel after work',
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (old != null)
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: Text(_copy(ctx, 'مسح الذاكرة', 'Erase memory')),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, draft.trim()),
            child: Text(_copy(ctx, 'حفظ', 'Save')),
          ),
        ],
      ),
    );
    if (!context.mounted ||
        next == null ||
        owner != ref.read(authProvider).value?.token) {
      return;
    }
    await ref
        .read(profileApiProvider)
        .request(
          'ai/memory',
          method: 'PUT',
          body: {'preferences': next.isEmpty ? null : next},
        );
    if (context.mounted) ref.invalidate(aiMemoryProvider);
  } catch (e) {
    if (context.mounted) {
      ref.invalidate(aiMemoryProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.unableToLoadData)));
    }
  }
}

enum AiPanel {
  chats,
  alerts,
  bookings,
  upcoming,
  repeat,
  memberships,
  cancel,
  reminder,
  reschedule,
}

class AiWorkspace extends ConsumerStatefulWidget {
  const AiWorkspace({
    super.key,
    required this.panel,
    this.minutes = 60,
    required this.onDeleted,
  });
  final AiPanel panel;
  final int minutes;
  final ValueChanged<String> onDeleted;
  @override
  ConsumerState<AiWorkspace> createState() => _AiWorkspaceState();
}

class _AiWorkspaceState extends ConsumerState<AiWorkspace> {
  late DetailFeed<Map<String, dynamic>> feed;
  late final String? owner;
  bool busy = false;
  String? error;
  String tr(String ar, String en) => _copy(context, ar, en);
  AiPanel get panel => widget.panel;
  @override
  void initState() {
    super.initState();
    owner = ref.read(authProvider).value?.token;
    feed = load();
  }

  bool get current => mounted && owner == ref.read(authProvider).value?.token;
  DetailFeed<Map<String, dynamic>> load() {
    final endpoint = switch (panel) {
      AiPanel.chats => 'ai/chats?',
      AiPanel.alerts => 'ai/alerts?',
      AiPanel.repeat => 'bookings?status=repeat&',
      AiPanel.memberships => 'bookings?status=active&',
      AiPanel.upcoming ||
      AiPanel.reminder ||
      AiPanel.reschedule => 'bookings?status=upcoming&',
      _ => 'bookings?status=all&',
    };
    return DetailFeed<Map<String, dynamic>>((page) async {
      final data = await ref
          .read(profileApiProvider)
          .request('${endpoint}per_page=8&page=$page');
      return DetailPage(
        (data['data'] as List).cast<Map<String, dynamic>>(),
        data['total'],
        page < data['last_page'] ? page + 1 : null,
      );
    })..more();
  }

  void refresh() {
    feed.dispose();
    setState(() => feed = load());
  }

  @override
  void dispose() {
    feed.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy || !mounted || !current) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted && current) {
        setState(
          () => error = e is AuthFailure
              ? e.message
              : context.l10n.unableToLoadData,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void done(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    Navigator.pop(context);
  }

  Widget item(Map<String, dynamic> row) {
    if (panel == AiPanel.chats || panel == AiPanel.alerts) {
      final chat = panel == AiPanel.chats;
      final path = chat
          ? 'ai/chats/${row['thread']}'
          : 'ai/alerts/${row['id']}';
      final date = DateTime.parse(
        chat
            ? row['updated_at']
            : row['booking_id'] != null
            ? row['due_at']
            : row['expires_at'],
      );
      final title = chat
          ? row['title'] as String
          : row['booking_id'] != null
          ? tr(
              'تذكير بالحجز #${row['booking_id']}',
              'Booking reminder #${row['booking_id']}',
            )
          : tr('تنبيه توفر حتى', 'Availability watch until');
      return ListTile(
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${membershipDate(date, context.l10n)} · ${membershipTime(date, context.l10n)}',
        ),
        onTap: !chat
            ? null
            : () => run(() async {
                final data = await ref.read(profileApiProvider).request(path);
                if (mounted && current) {
                  Navigator.pop(context, {...data, 'thread': row['thread']});
                }
              }),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: tr('حذف', 'Delete'),
          onPressed: () => run(() async {
            if (!await confirmAi(
                  context,
                  tr('حذف؟', 'Delete?'),
                  title,
                  tr('حذف', 'Delete'),
                ) ||
                !mounted ||
                !current) {
              return;
            }
            await ref.read(profileApiProvider).request(path, method: 'DELETE');
            if (!mounted || !current) return;
            if (chat) widget.onDeleted(row['thread']);
            refresh();
          }),
        ),
      );
    }
    final booking = Membership(row);
    final l = context.l10n;
    final upcoming =
        booking.isSlot &&
        row['status'] == 'confirmed' &&
        booking.start?.isAfter(DateTime.now()) == true;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              booking.name(l),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text('${booking.packageName(l)} · ${booking.status(l)}'),
            Text(booking.dates(l)),
            Wrap(
              spacing: 6,
              children: [
                if (upcoming)
                  TextButton.icon(
                    onPressed: () => run(() => remind(booking)),
                    icon: const Icon(Icons.alarm_add),
                    label: Text(tr('ذكّرني', 'Remind me')),
                  ),
                if (panel == AiPanel.repeat)
                  TextButton(
                    onPressed: () => run(() => repeat(booking)),
                    child: Text(tr('احجز مجددًا', 'Book again')),
                  ),
                if (upcoming && panel != AiPanel.repeat)
                  TextButton(
                    onPressed: () => run(() => repeat(booking, change: true)),
                    child: Text(tr('تغيير الموعد', 'Change time')),
                  ),
                if ((booking.pending || row['status'] == 'confirmed') &&
                    (panel == AiPanel.cancel ||
                        panel == AiPanel.bookings ||
                        panel == AiPanel.upcoming))
                  TextButton(
                    onPressed: () => run(() => cancel(booking)),
                    child: Text(tr('إلغاء الحجز', 'Cancel booking')),
                  ),
                TextButton(
                  onPressed: () => context.push('/memberships/${booking.id}'),
                  child: Text(tr('التفاصيل', 'Details')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> cancel(Membership b) async {
    if (!await confirmAi(
          context,
          tr('إلغاء الحجز؟', 'Cancel booking?'),
          [
            b.name(context.l10n),
            b.packageName(context.l10n),
            b.dates(context.l10n),
            b.reference,
            if (b.json['cancellation_policy_snapshot'] != null)
              b.json['cancellation_policy_snapshot'],
          ].join('\n'),
          tr('تأكيد الإلغاء', 'Confirm cancellation'),
        ) ||
        !mounted ||
        !current) {
      return;
    }
    await ref
        .read(profileApiProvider)
        .request('bookings/${b.id}/cancel', method: 'POST');
    if (!mounted || !current) return;
    ref.invalidate(membershipProvider(b.id));
    ref.invalidate(profileProvider);
    done(tr('تم إلغاء الحجز', 'Booking cancelled'));
  }

  Future<void> remind(Membership b) async {
    final options = {widget.minutes, 15, 30, 60, 120, 1440};
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(
          tr(
            'تأكيد تذكير قبل حجز ${b.name(ctx.l10n)}',
            'Confirm reminder for ${b.name(ctx.l10n)}',
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(b.dates(ctx.l10n)),
          ),
          for (final n in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, n),
              child: Text(tr('قبل $n دقيقة', '$n minutes before')),
            ),
        ],
      ),
    );
    if (!mounted || !current || minutes == null) return;
    await ref
        .read(profileApiProvider)
        .request(
          'ai/alerts',
          method: 'POST',
          body: {'booking_id': int.parse(b.id), 'minutes': minutes},
        );
    if (mounted && current) done(tr('تم ضبط التذكير', 'Reminder scheduled'));
  }

  Future<void> repeat(Membership b, {bool change = false}) async {
    final venue = await ref.read(venueRepositoryProvider).openPlace(b.placeId);
    if (!mounted || !current) return;
    if (!b.isSlot) {
      final package = b.package['package'];
      if (package is! Map<String, dynamic>) {
        context.push('/places/${b.placeId}/packages', extra: venue);
      } else {
        context.push(
          '/checkout',
          extra: MembershipCheckout(venue, PlacePackage.fromJson(package)),
        );
      }
      return;
    }
    final today = DateTime.parse(riyadhToday());
    final day = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      initialDate: today,
    );
    if (day == null || !mounted || !current) return;
    final duration = b.end!.difference(b.start!).inMinutes;
    final resource = PlaceResource(
      '${b.slot['resource_id']}',
      b.packageName(context.l10n),
      [duration],
    );
    final repo = ref.read(placeDetailsRepositoryProvider);
    final slots = DetailFeed<PlaceSlot>(
      (page) => repo.slots(resource.id, day, duration, page: page),
    )..more();
    final slot = await showModalBottomSheet<PlaceSlot>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => DetailFeedList<PlaceSlot>(
        feed: slots,
        header: Text(
          '${resource.name} · $duration ${tr('دقيقة', 'min')}\n${tr('الموعد السابق', 'Previous time')} · ${membershipTime(b.start, ctx.l10n)}',
        ),
        itemBuilder: (s) => ListTile(
          enabled: s.available,
          title: Text(s.timeLabel(ctx.l10n)),
          trailing: Text(
            s.available ? ctx.l10n.sar2('${s.price}') : ctx.l10n.booked,
          ),
          onTap: () => Navigator.pop(ctx, s),
        ),
      ),
    );
    slots.dispose();
    if (!mounted || !current || slot == null) return;
    if (change) {
      final when =
          '${membershipDate(slot.start, context.l10n)} · ${slot.timeLabel(context.l10n)}';
      final phone = venue.whatsapp.replaceAll(RegExp(r'\D'), '');
      if (phone.isEmpty) {
        throw AuthFailure(context.l10n.whatsappIsUnavailableForThisVenue);
      }
      if (!await confirmAi(
            context,
            tr('طلب تغيير الموعد', 'Request a time change'),
            tr(
              '$when\nيبقى الحجز كما هو حتى يوافق المكان.',
              '$when\nYour original booking stays in place until the venue approves.',
            ),
            tr('فتح واتساب', 'Open WhatsApp'),
          ) ||
          !mounted ||
          !current) {
        return;
      }
      await openMembershipLink(
        context,
        Uri.https('wa.me', '/$phone', {
          'text': tr(
            'ممكن أغيّر موعد الحجز ${b.reference} إلى $when؟',
            'Could I move booking ${b.reference} to $when?',
          ),
        }),
      );
    } else {
      context.push(
        '/slot-checkout',
        extra: SlotCheckout(venue, resource, slot),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, next) {
      if (!next.isLoading && next.value?.token != owner) {
        final route = ModalRoute.of(context);
        if (route != null) Navigator.of(context).removeRoute(route);
      }
    });
    final title = switch (panel) {
      AiPanel.chats => tr('المحادثات', 'Chat history'),
      AiPanel.alerts => tr('تنبيهاتي', 'My alerts'),
      AiPanel.repeat => tr('احجز مجددًا', 'Book again'),
      AiPanel.memberships => tr('اشتراكاتي', 'Memberships'),
      AiPanel.cancel => tr('اختيار حجز للإلغاء', 'Select a booking to cancel'),
      AiPanel.upcoming => tr('الحجوزات القادمة', 'Upcoming bookings'),
      AiPanel.reminder => tr('تذكير بالحجز', 'Booking reminder'),
      AiPanel.reschedule => tr('تغيير الموعد', 'Change booking time'),
      _ => tr('حجوزاتي', 'My bookings'),
    };
    return SafeArea(
      child: Column(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(error!)),
          Expanded(
            child: AbsorbPointer(
              absorbing: busy,
              child: DetailFeedList(feed: feed, itemBuilder: item),
            ),
          ),
        ],
      ),
    );
  }
}
