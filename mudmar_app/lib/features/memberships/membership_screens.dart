import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/design/app_theme.dart';
import '../auth/auth_controller.dart';
import '../profile/profile_controller.dart';
import '../profile/profile_screens.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import 'membership.dart';
import 'membership_widgets.dart';

final membershipProvider = FutureProvider.autoDispose
    .family<Membership, String>((ref, id) async {
      ref.watch(authProvider.select((value) => value.value?.token));
      final booking = Membership(
        await ref.read(profileApiProvider).request('bookings/$id'),
      );
      final expiry = booking.end;
      if (expiry != null && expiry.isAfter(DateTime.now())) {
        final timer = Timer(
          expiry.difference(DateTime.now()),
          ref.invalidateSelf,
        );
        ref.onDispose(timer.cancel);
      }
      return booking;
    }, retry: (_, _) => null);
final accessProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
      ref.watch(authProvider.select((value) => value.value?.token));
      return ref.read(profileApiProvider).request('bookings/$id/access');
    }, retry: (_, _) => null);

Future<void> openMembershipLink(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذر فتح الرابط. حاول مرة أخرى.')),
    );
  }
}

Widget contactMembership(BuildContext context, Membership booking) {
  final phone = (booking.place['whatsapp'] as String? ?? '').replaceAll(
    RegExp(r'\D'),
    '',
  );
  return TextButton(
    onPressed: phone.isEmpty
        ? null
        : () => openMembershipLink(
            context,
            Uri.https('wa.me', '/$phone', {
              'text': 'مرحبًا، أود متابعة طلب الاشتراك ${booking.reference}',
            }),
          ),
    child: Text(
      phone.isEmpty
          ? 'واتساب غير متاح لهذا المكان'
          : 'تواصل مع المكان عبر واتساب',
    ),
  );
}

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});
  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  final scroll = ScrollController();
  final rows = <Membership>[];
  int? next = 1;
  int generation = 0;
  String filter = 'all';
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 300) load();
    });
    Future.microtask(load);
  }

  Future<void> load() async {
    if (busy || next == null) return;
    final run = generation, page = next!, selected = filter;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await ref
          .read(profileApiProvider)
          .request('bookings?page=$page&per_page=10&status=$selected');
      if (!mounted || run != generation) return;
      setState(() {
        rows.addAll(
          (data['data'] as List).map(
            (row) => Membership(row as Map<String, dynamic>),
          ),
        );
        next = page < (data['last_page'] as int) ? page + 1 : null;
        busy = false;
      });
    } catch (e) {
      if (mounted && run == generation) {
        setState(() {
          busy = false;
          error = '$e';
        });
      }
    }
  }

  Future<void> refresh([String? status]) async {
    generation++;
    setState(() {
      filter = status ?? filter;
      rows.clear();
      next = 1;
      busy = false;
      error = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    await load();
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider.select((auth) => auth.value?.token), (
      previous,
      current,
    ) {
      if (previous != null && previous != current) {
        generation++;
        if (mounted) context.go('/profile');
      }
    });
    if (ref.watch(authProvider).value == null) return const ProfileScreen();
    final empty = rows.isEmpty && !busy && error == null && filter == 'all';
    return DiscoveryShell(
      child: Column(
        children: [
          PageHeading(
            'حجوزاتي',
            subtitle: empty
                ? 'بدايتك الرياضية تستحق اختيارًا مناسبًا'
                : 'رحلتك الرياضية، في مكان واحد',
            bottomPadding: 14,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  if (!empty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final tab in {
                            'all': 'الكل',
                            'active': 'نشط',
                            'pending': 'بانتظار التأكيد',
                            'expired': 'منتهي',
                          }.entries)
                            Expanded(
                              child: Semantics(
                                selected: filter == tab.key,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    backgroundColor: filter == tab.key
                                        ? AppColors.brand
                                        : Colors.white,
                                    foregroundColor: filter == tab.key
                                        ? Colors.white
                                        : AppColors.brand,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    textStyle: const TextStyle(
                                      fontFamily: 'ThmanyahSans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: () => refresh(tab.key),
                                  child: Text(
                                    tab.value,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  for (final booking in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _MembershipCard(booking: booking),
                    ),
                  if (busy)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (error != null)
                    TextButton(
                      onPressed: load,
                      child: Text('$error · إعادة المحاولة'),
                    ),
                  if (empty) ...[
                    const SizedBox(height: 50),
                    MembershipBox(
                      soft: true,
                      padding: 28,
                      child: Column(
                        children: [
                          SizedBox(
                            width: 88,
                            height: 88,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const MembershipIcon('1f1ae', size: 88),
                                const MembershipIcon('2bbe9', size: 44),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const DetailText(
                            'اشتراكك الأول ينتظرك',
                            size: 24,
                            bold: true,
                            align: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          const DetailText(
                            'اختر المكان والباقة المناسبة،\nوستجد تفاصيل اشتراكك هنا.',
                            size: 14,
                            color: AppColors.muted,
                            align: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    MembershipAction(
                      'اكتشف الأماكن',
                      onTap: () => context.go('/'),
                    ),
                  ],
                  if (!busy && error == null && rows.isEmpty && !empty)
                    const MembershipNotice(
                      'لا توجد اشتراكات بهذه الحالة',
                      'اختر حالة أخرى لعرض طلباتك.',
                    ),
                  if (!busy && error == null && next != null && rows.isNotEmpty)
                    TextButton(
                      onPressed: load,
                      child: const Text('تحميل المزيد'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push('/memberships/${booking.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!booking.isSlot)
            SizedBox(
              height: 98,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MembershipPhoto(booking.photo),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x1A050D0A), Color(0xE6050D0A)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: booking.active ? AppColors.lime : AppColors.soft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DetailText(
                        booking.status,
                        size: 11,
                        bold: true,
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    left: 16,
                    bottom: 12,
                    child: DetailText(
                      booking.name,
                      size: 18,
                      bold: true,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                if (booking.isSlot) ...[
                  DetailText(
                    '${booking.status} · حجز موعد',
                    size: 11,
                    color: AppColors.brand,
                  ),
                  DetailText(booking.name, bold: true, size: 18),
                ],
                DetailText(booking.packageName, size: 13, bold: true),
                DetailText(booking.dates, size: 11, color: AppColors.muted),
                Row(
                  children: [
                    Expanded(
                      child: DetailText(
                        booking.price,
                        size: 18,
                        bold: true,
                        color: AppColors.brand,
                      ),
                    ),
                    DetailText(
                      booking.isSlot
                          ? 'عرض تفاصيل الحجز'
                          : booking.active
                          ? 'عرض بطاقة الدخول'
                          : booking.expired
                          ? 'استعرض الباقات'
                          : 'متابعة الطلب',
                      size: 12,
                      bold: true,
                      color: AppColors.brand,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class MembershipScreen extends ConsumerWidget {
  const MembershipScreen({
    super.key,
    required this.id,
    this.submitted,
    this.access = false,
  });
  final String id;
  final Membership? submitted;
  final bool access;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (submitted != null) return _Submitted(booking: submitted!);
    final state = ref.watch(membershipProvider(id));
    return state.when(
      loading: () => const DiscoveryShell(
        navigation: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => MembershipPage(
        title: access ? 'بطاقة الدخول' : 'تفاصيل الطلب',
        subtitle: 'تعذر تحميل البيانات',
        children: [
          Text('$e'),
          MembershipAction(
            'إعادة المحاولة',
            onTap: () {
              ref.invalidate(membershipProvider(id));
              ref.invalidate(accessProvider(id));
            },
          ),
        ],
      ),
      data: (booking) =>
          access ? _Access(booking: booking) : _Details(booking: booking),
    );
  }
}

class _Submitted extends StatelessWidget {
  const _Submitted({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context) => MembershipPage(
    title: 'تم إرسال طلبك',
    subtitle: 'خطوتك الأولى وصلت للنادي',
    children: [
      MembershipBox(
        soft: true,
        padding: 18,
        child: Column(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const MembershipIcon('21d7a', size: 56),
                  const MembershipIcon('fbc8f', size: 24),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const DetailText(
              'بانتظار تأكيد المكان',
              size: 23,
              bold: true,
              color: AppColors.brand,
              align: TextAlign.center,
            ),
            const SizedBox(height: 7),
            const DetailText(
              'الطلب مُرسل، والاشتراك لم يتفعّل بعد.',
              size: 12,
              color: AppColors.muted,
              align: TextAlign.center,
            ),
          ],
        ),
      ),
      MembershipSummary(
        name: booking.name,
        detail: booking.packageName,
        meta: booking.duration,
        photo: booking.photo,
      ),
      MembershipBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              children: [
                const Expanded(
                  child: DetailText(
                    'رقم الطلب',
                    size: 13,
                    color: AppColors.muted,
                  ),
                ),
                Flexible(
                  child: Text(
                    booking.reference,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
              ],
            ),
            DetailText(
              'طريقة التأكيد: ${booking.method}',
              size: 13,
              bold: true,
            ),
            DetailText(
              booking.method == 'واتساب'
                  ? 'أكمل التأكيد مع المكان، ثم تابع حالة الطلب من حجوزاتي.'
                  : 'انتظر تأكيد المكان قبل الزيارة، وأكمل الدفع عند الوصول.',
              size: 13,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
      MembershipAction(
        'متابعة حالة الطلب',
        onTap: () => context.replace('/memberships/${booking.id}'),
      ),
      if (booking.method == 'واتساب')
        contactMembership(context, booking)
      else
        const DetailText(
          'لن يبدأ الاشتراك قبل تأكيد المكان',
          size: 13,
          color: AppColors.muted,
          align: TextAlign.center,
        ),
    ],
  );
}

class _Details extends ConsumerWidget {
  const _Details({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    return MembershipPage(
      onRefresh: () async {
        ref.invalidate(membershipProvider(b.id));
        await ref.read(membershipProvider(b.id).future);
      },
      title: b.isSlot
          ? 'تفاصيل الحجز'
          : b.expired || b.active
          ? 'تفاصيل الاشتراك'
          : 'تفاصيل الطلب',
      subtitle: b.isSlot
          ? 'كل تفاصيل موعدك في مكان واحد'
          : b.expired
          ? 'اشتراك سابق'
          : 'تابع الخطوة القادمة لاشتراكك',
      children: [
        MembershipBox(
          soft: true,
          padding: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 46,
                    height: 46,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const MembershipIcon('fbcce', size: 46),
                        MembershipIcon(
                          b.active ||
                                  (b.isSlot && b.json['status'] == 'confirmed')
                              ? 'fbc8f'
                              : b.pending || b.expired
                              ? '8357d'
                              : 'da305',
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        DetailText(
                          b.isSlot
                              ? 'حجز ${b.reference}'
                              : b.expired
                              ? 'اشتراك سابق'
                              : 'طلب ${b.reference}',
                          size: 12,
                          bold: true,
                          color: AppColors.brand,
                        ),
                        DetailText(
                          b.isSlot
                              ? b.status
                              : b.active
                              ? 'اشتراكك نشط'
                              : b.pending
                              ? 'بانتظار تأكيد المكان'
                              : b.expired
                              ? 'انتهت مدة الاشتراك'
                              : 'لم يتم تفعيل الطلب',
                          size: 21,
                          bold: true,
                          color: AppColors.brand,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              DetailText(
                b.isSlot
                    ? b.dates
                    : b.pending
                    ? 'الطلب مُرسل، ولن يبدأ الاشتراك قبل التأكيد.'
                    : b.expired
                    ? 'انتهت صلاحية الاشتراك، ورمز الدخول غير صالح.'
                    : b.active
                    ? b.dates
                    : 'راجع المكان لمعرفة التفاصيل قبل إرسال طلب جديد.',
                size: 12,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
        MembershipSummary(
          name: b.name,
          detail: b.packageName,
          meta: '${b.price} · ${b.method}',
          photo: b.photo,
        ),
        if (b.isSlot)
          MembershipNotice(
            b.json['status'] == 'confirmed'
                ? 'حجزك مؤكد'
                : 'حالة الحجز: ${b.status}',
            b.json['status'] == 'confirmed'
                ? 'الدفع عند الوصول إلى المكان. احتفظ برقم الحجز للرجوع إليه.'
                : 'راجع حالة الحجز قبل التوجه إلى المكان.',
          )
        else if (b.pending) ...[
          _Timeline(
            'تم إرسال الطلب',
            membershipDate(DateTime.tryParse('${b.json['created_at']}')),
            'fbc8f',
          ),
          const _Timeline(
            'بانتظار تأكيد المكان',
            'قد يتواصل معك المكان لإتمام التفاصيل',
            '4d96a',
          ),
          const _Timeline(
            'تفعيل الاشتراك',
            'تظهر التواريخ ورمز الدخول بعد التفعيل',
            'eecd4',
          ),
          const MembershipNotice(
            'قبل زيارتك للنادي',
            'انتظر تأكيد الطلب. رمز الدخول لا يكون متاحًا للطلبات المعلّقة.',
          ),
        ] else if (b.expired)
          const MembershipNotice(
            'جاهز ترجع للتمرين؟',
            'راجع الأسعار والباقات الحالية قبل إنشاء طلب اشتراك جديد.',
          )
        else if (!b.active && !b.isSlot)
          const MembershipNotice(
            'ما الخطوة التالية؟',
            'تواصل مع المكان لتوضيح سبب عدم قبول الطلب، أو استعرض باقة أخرى تناسبك.',
            soft: false,
          ),
        if (b.active)
          MembershipAction(
            'عرض بطاقة الدخول',
            onTap: () => context.push('/memberships/${b.id}/access'),
          ),
        MembershipAction(
          b.expired
              ? 'استعرض الباقات الحالية'
              : !b.pending && !b.active && !b.isSlot
              ? 'اختيار باقة أخرى'
              : 'عرض تفاصيل المكان',
          onTap: () => context.push(
            '/places/${b.placeId}${b.expired || (!b.pending && !b.active && !b.isSlot) ? '/packages' : ''}',
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline(this.title, this.detail, this.icon);
  final String title, detail, icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        MembershipIcon(icon, size: 20),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 5,
            children: [
              DetailText(title, size: 14, bold: true),
              DetailText(detail, size: 11, color: AppColors.muted),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Access extends ConsumerWidget {
  const _Access({required this.booking});
  final Membership booking;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    if (!b.active) {
      return MembershipPage(
        title: 'بطاقة الدخول',
        subtitle: 'الاشتراك غير نشط',
        children: [
          const MembershipNotice(
            'رمز الدخول غير متاح',
            'تأكد من تفعيل الاشتراك وصلاحيته قبل زيارة النادي.',
          ),
          MembershipAction(
            'تحديث الحالة',
            onTap: () {
              ref.invalidate(membershipProvider(b.id));
              ref.invalidate(accessProvider(b.id));
            },
          ),
        ],
      );
    }
    final pass = ref.watch(accessProvider(b.id));
    return MembershipPage(
      title: 'بطاقة الدخول',
      subtitle: 'أظهر الرمز عند وصولك للنادي',
      children: [
        MembershipBox(
          color: AppColors.brand,
          padding: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: DetailText(
                      'مضمار',
                      size: 18,
                      bold: true,
                      color: Colors.white,
                    ),
                  ),
                  DetailText(
                    'نشط',
                    size: 12,
                    bold: true,
                    color: AppColors.lime,
                  ),
                ],
              ),
              DetailText(b.name, size: 23, bold: true, color: Colors.white),
              DetailText(b.packageName, color: Colors.white),
              DetailText(
                'صالحة حتى ${membershipDate(b.end)}',
                size: 12,
                color: Colors.white,
              ),
            ],
          ),
        ),
        MembershipBox(
          padding: 24,
          child: pass.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Column(
              children: [
                const Text('تعذر عرض رمز الدخول'),
                TextButton(
                  onPressed: () => ref.invalidate(accessProvider(b.id)),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
            data: (data) => Column(
              spacing: 8,
              children: [
                const DetailText('رمز الدخول', color: AppColors.muted),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SelectableText(
                    '${data['code']}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
                const DetailText(
                  'أظهر الرمز لموظف الاستقبال',
                  size: 12,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
        Row(
          spacing: 10,
          children: [
            for (final field in [
              ('تاريخ البداية', b.start, 'b0eab'),
              ('تاريخ الانتهاء', b.end, '70fb2'),
            ])
              Expanded(
                child: MembershipBox(
                  padding: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Row(
                        children: [
                          MembershipIcon(field.$3),
                          const SizedBox(width: 6),
                          Flexible(
                            child: DetailText(
                              field.$1,
                              size: 15,
                              bold: true,
                              color: AppColors.brand,
                            ),
                          ),
                        ],
                      ),
                      DetailText(
                        membershipDate(field.$2),
                        size: 11,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        MembershipAction(
          'الاتجاهات إلى المكان',
          onTap: () => openMembershipLink(
            context,
            Uri.https('www.google.com', '/maps/dir/', {
              'api': '1',
              'destination':
                  b.place['latitude'] != null && b.place['longitude'] != null
                  ? '${b.place['latitude']},${b.place['longitude']}'
                  : '${b.name} ${b.place['address'] ?? ''}',
            }),
          ),
        ),
        contactMembership(context, b),
      ],
    );
  }
}
