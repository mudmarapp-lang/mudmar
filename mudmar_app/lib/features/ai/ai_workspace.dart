import '../../core/design/shimmer.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/app_theme.dart';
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
import 'ai_workspace_ui.dart';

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
  String action, {
  IconData icon = Icons.notifications_active_outlined,
  bool destructive = false,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => WorkspaceDialog(
          title: title,
          icon: icon,
          danger: destructive,
          children: [
            WorkspaceCard(child: Text(details)),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(ctx).colorScheme.error,
                    )
                  : null,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action, textAlign: TextAlign.center),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.l10n.back),
            ),
          ],
        ),
      ) ??
      false;
}

Future<void> editMemory(BuildContext context, WidgetRef ref) async {
  final owner = ref.read(authProvider).value?.token;
  final saved = await showDialog<String>(
    context: context,
    builder: (_) => _MemoryEditor(owner),
  );
  if (!context.mounted ||
      saved == null ||
      owner != ref.read(authProvider).value?.token) {
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        saved.isEmpty
            ? _copy(context, 'تم مسح الذاكرة', 'Memory erased')
            : _copy(context, 'تم حفظ التفضيلات', 'Preferences saved'),
      ),
    ),
  );
}

class _MemoryEditor extends ConsumerStatefulWidget {
  const _MemoryEditor(this.owner);
  final String? owner;
  @override
  ConsumerState<_MemoryEditor> createState() => _MemoryEditorState();
}

class _MemoryEditorState extends ConsumerState<_MemoryEditor> {
  String? draft;
  bool saving = false, failed = false;
  String tr(String ar, String en) => _copy(context, ar, en);

  Future<void> save(String value) async {
    if (saving) return;
    if (value.isEmpty &&
        !await confirmAi(
          context,
          tr('مسح الذاكرة؟', 'Erase memory?'),
          tr(
            'سيحذف المساعد تفضيلاتك المحفوظة. ستبقى محادثاتك كما هي.',
            'Your saved preferences will be deleted. Your chats will stay in your history.',
          ),
          tr('مسح الذاكرة', 'Erase memory'),
          icon: Icons.delete_outline,
          destructive: true,
        )) {
      return;
    }
    if (!mounted || widget.owner != ref.read(authProvider).value?.token) return;
    setState(() {
      saving = true;
      failed = false;
    });
    try {
      await ref
          .read(profileApiProvider)
          .request(
            'ai/memory',
            method: 'PUT',
            body: {'preferences': value.isEmpty ? null : value},
          );
      if (!mounted || widget.owner != ref.read(authProvider).value?.token) {
        return;
      }
      ref.invalidate(aiMemoryProvider);
      Navigator.pop(context, value);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, next) {
      if (!next.isLoading && next.value?.token != widget.owner) {
        final route = ModalRoute.of(context);
        if (route != null) Navigator.of(context).removeRoute(route);
      }
    });
    final memory = ref.watch(aiMemoryProvider);
    final old = memory.asData?.value ?? '';
    final value = (draft ?? old).trim();
    return WorkspaceDialog(
      title: tr('ذاكرة المساعد', 'Assistant memory'),
      icon: Icons.psychology_outlined,
      busy: saving,
      children: [
        if (saving)
          const LinearProgressIndicator()
        else if (memory.isLoading)
          const SkeletonRows(count: 2)
        else if (memory.hasError) ...[
          Text(context.l10n.unableToLoadData),
          OutlinedButton(
            onPressed: () => ref.invalidate(aiMemoryProvider),
            child: Text(tr('إعادة المحاولة', 'Try again')),
          ),
        ] else ...[
          Text(
            tr(
              'تفضيلاتك اختيارية وتُرسل مع كل طلب جديد للمساعد. يمكنك تعديلها أو مسحها في أي وقت.',
              'These optional preferences are sent with each new assistant request. Edit or erase them anytime.',
            ),
          ),
          TextFormField(
            initialValue: draft ?? old,
            maxLength: 500,
            minLines: 3,
            maxLines: 6,
            onChanged: (v) => setState(() => draft = v),
            decoration: InputDecoration(
              labelText: tr('تفضيلاتي', 'My preferences'),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: tr(
                'مثلاً، أفضل البادل الداخلي مساءً',
                'For example, I prefer indoor padel after work',
              ),
              hintMaxLines: 2,
            ),
          ),
          if (failed)
            Semantics(
              liveRegion: true,
              child: Text(
                tr(
                  'تعذّر حفظ التغييرات. حاول مرة أخرى.',
                  'Couldn’t save changes. Try again.',
                ),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: value == old.trim() || value.isEmpty
                ? null
                : () => save(value),
            child: Text(tr('حفظ', 'Save')),
          ),
          if (old.isNotEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => save(''),
              icon: const Icon(Icons.delete_outline),
              label: Text(tr('مسح الذاكرة', 'Erase memory')),
            ),
        ],
      ],
    );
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
      return WorkspaceCard(
        onTap: !chat
            ? null
            : () => run(() async {
                final data = await ref.read(profileApiProvider).request(path);
                if (mounted && current) {
                  Navigator.pop(context, {...data, 'thread': row['thread']});
                }
              }),
        child: Row(
          children: [
            WorkspaceIcon(
              chat
                  ? Icons.chat_bubble_outline_rounded
                  : row['booking_id'] != null
                  ? Icons.alarm
                  : Icons.notifications_active_outlined,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: chat ? 2 : null,
                    overflow: chat ? TextOverflow.ellipsis : null,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${membershipDate(date, context.l10n)} · ${membershipTime(date, context.l10n)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.muted,
                size: 21,
              ),
              tooltip: tr('حذف', 'Delete'),
              onPressed: () => run(() async {
                if (!await confirmAi(
                      context,
                      chat
                          ? tr('حذف المحادثة؟', 'Delete chat?')
                          : tr('حذف التنبيه؟', 'Delete alert?'),
                      title,
                      tr('حذف', 'Delete'),
                      icon: Icons.delete_outline,
                      destructive: true,
                    ) ||
                    !mounted ||
                    !current) {
                  return;
                }
                await ref
                    .read(profileApiProvider)
                    .request(path, method: 'DELETE');
                if (!mounted || !current) return;
                if (chat) widget.onDeleted(row['thread']);
                refresh();
              }),
            ),
          ],
        ),
      );
    }
    final booking = Membership(row);
    final l = context.l10n;
    final upcoming =
        booking.isSlot &&
        booking.bookingState == 'confirmed' &&
        booking.start?.isAfter(DateTime.now()) == true;
    final cancellable =
        booking.canCancel &&
        {AiPanel.cancel, AiPanel.bookings, AiPanel.upcoming}.contains(panel);
    final statusColor = booking.pending
        ? const Color(0xff875000)
        : booking.active || upcoming
        ? AppColors.brand
        : AppColors.muted;
    return WorkspaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              WorkspaceIcon(
                booking.isSlot
                    ? Icons.calendar_month_outlined
                    : Icons.card_membership_rounded,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.name(l),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(booking.packageName(l)),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  booking.status(l),
                  style: TextStyle(
                    fontSize: 13,
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (booking.dates(l) != booking.status(l))
                Text(booking.dates(l), style: const TextStyle(fontSize: 13)),
            ],
          ),
          if (booking.active &&
              booking.entitlement['remaining_sessions'] != null)
            Text(
              tr(
                "الجلسات المتبقية: ${booking.entitlement['remaining_sessions']}",
                "Sessions left: ${booking.entitlement['remaining_sessions']}",
              ),
            ),
          const Divider(height: 1, color: AppColors.line),
          if (panel == AiPanel.repeat)
            FilledButton.icon(
              onPressed: () => run(() => repeat(booking)),
              icon: const Icon(Icons.replay),
              label: Text(tr('احجز مجددًا', 'Book again')),
            ),
          Wrap(
            spacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () async {
                  await context.push('/memberships/${booking.id}');
                  if (current) refresh();
                },
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(tr('التفاصيل', 'Details')),
              ),
              if (upcoming)
                TextButton.icon(
                  onPressed: () => run(() => remind(booking)),
                  icon: const Icon(Icons.alarm_add),
                  label: Text(tr('ذكّرني', 'Remind me')),
                ),
              if (upcoming && panel != AiPanel.repeat)
                TextButton.icon(
                  onPressed: () => run(() => repeat(booking, change: true)),
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: Text(tr('تغيير الموعد', 'Change time')),
                ),
              if (cancellable)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => run(() => cancel(booking)),
                  child: Text(tr('إلغاء الحجز', 'Cancel booking')),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> cancel(Membership b) async {
    if (!b.canCancel) return;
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
          icon: Icons.event_busy_outlined,
          destructive: true,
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
    final options = {widget.minutes, 15, 30, 60, 120, 1440}.toList()..sort();
    var selected = widget.minutes;
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => WorkspaceDialog(
          title: _copy(ctx, 'تذكير بالحجز', 'Booking reminder'),
          icon: Icons.alarm_add,
          children: [
            WorkspaceCard(
              child: Text('${b.name(ctx.l10n)}\n${b.dates(ctx.l10n)}'),
            ),
            Text(
              _copy(
                ctx,
                'ذكّرني قبل الموعد بـ',
                'Remind me before the booking by',
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final n in options)
                  ChoiceChip(
                    selected: selected == n,
                    selectedColor: AppColors.lime,
                    onSelected: (_) => update(() => selected = n),
                    label: Text(switch (n) {
                      60 => _copy(ctx, 'ساعة', '1 hour'),
                      120 => _copy(ctx, 'ساعتين', '2 hours'),
                      1440 => _copy(ctx, 'يوم', '1 day'),
                      _ => _copy(ctx, '$n دقيقة', '$n min'),
                    }),
                  ),
              ],
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selected),
              child: Text(_copy(ctx, 'ضبط التذكير', 'Set reminder')),
            ),
          ],
        ),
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
      helpText: change
          ? tr('اختر الموعد الجديد', 'Choose a new date')
          : tr('اختر تاريخ الحجز', 'Choose a booking date'),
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
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      builder: (ctx) => WorkspaceSheet(
        title: _copy(ctx, 'اختر الوقت', 'Choose a time'),
        icon: Icons.schedule,
        child: DetailFeedList<PlaceSlot>(
          feed: slots,
          empty: _copy(
            ctx,
            'لا توجد مواعيد لهذا اليوم',
            'No time slots for this date',
          ),
          header: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${resource.name} · $duration ${_copy(ctx, 'دقيقة', 'min')}',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                Text(
                  formatDate(
                    day,
                    ctx.l10n.localeName,
                    _copy(ctx, 'EEEE، d MMMM y', 'EEEE, d MMMM y'),
                  ),
                ),
                Text(
                  '${_copy(ctx, 'الموعد السابق', 'Previous time')} · ${membershipTime(b.start, ctx.l10n)}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          itemBuilder: (s) => WorkspaceCard(
            onTap: s.available ? () => Navigator.pop(ctx, s) : null,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(
                  s.timeLabel(ctx.l10n),
                  style: TextStyle(
                    color: s.available ? AppColors.ink : AppColors.muted,
                  ),
                ),
                Text(
                  s.available ? ctx.l10n.sar2('${s.price}') : ctx.l10n.booked,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: s.available ? AppColors.brand : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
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
            icon: Icons.edit_calendar_outlined,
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
    final (icon, empty) = switch (panel) {
      AiPanel.chats => (
        Icons.history,
        tr(
          'ستظهر محادثاتك هنا بعد أول رسالة.',
          'Your chats will appear here after your first message.',
        ),
      ),
      AiPanel.alerts => (
        Icons.notifications_outlined,
        tr(
          'لا توجد تنبيهات. يمكنك ضبط تذكير من حجوزاتك القادمة.',
          'No alerts yet. Set a reminder from an upcoming booking.',
        ),
      ),
      AiPanel.repeat => (
        Icons.replay,
        tr(
          'لا توجد حجوزات سابقة متاحة لإعادة الحجز.',
          'No previous bookings available to book again.',
        ),
      ),
      AiPanel.memberships => (
        Icons.card_membership,
        tr('ليس لديك اشتراكات نشطة حاليًا.', 'You have no active memberships.'),
      ),
      AiPanel.bookings || AiPanel.cancel => (
        Icons.calendar_month_outlined,
        tr('ليس لديك حجوزات حتى الآن.', 'You have no bookings yet.'),
      ),
      _ => (
        Icons.event_available_outlined,
        tr('لا توجد حجوزات قادمة.', 'You have no upcoming bookings.'),
      ),
    };
    return WorkspaceSheet(
      title: title,
      icon: icon,
      busy: busy,
      error: error,
      child: ListenableBuilder(
        listenable: feed,
        builder: (context, _) {
          if (feed.items.isEmpty && !feed.failed) {
            if (feed.loading) {
              return const SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: SkeletonRows(count: 5, thumbnail: true),
              );
            }
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 14,
                  children: [
                    Icon(icon, size: 48, color: AppColors.brand),
                    Text(empty, textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          return DetailFeedList(feed: feed, itemBuilder: item);
        },
      ),
    );
  }
}
