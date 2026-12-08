import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../auth/auth_sheet.dart';
import '../compare/compare_controller.dart';
import '../discovery/domain/venue.dart';
import '../discovery/presentation/discovery_controller.dart';
import '../discovery/presentation/place_time_booking.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/venue_card.dart';
import 'ai_assistant.dart';

class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});
  @override
  ConsumerState<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final messages = <({bool user, String text})>[];
  Map<String, dynamic> preferences = {};
  final venues = <Venue>[];
  VenueQuery? query;
  int? nextPage;
  bool busy = false, paging = false;
  String? error, pageError, retryMessage;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    scroll.addListener(onScroll);
  }

  void onScroll() {
    if (scroll.position.userScrollDirection == ScrollDirection.idle) return;
    if (scroll.position.extentAfter < 250 &&
        nextPage != null &&
        !busy &&
        !paging &&
        pageError == null) {
      more();
    }
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void revealLatest({bool whileBusy = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (whileBusy && !busy) return;
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> send(String text, {bool retry = false}) async {
    text = text.trim();
    if (busy || text.isEmpty) return;
    if (text.length > 2000) return;
    await requireAuth(context, () async {
      if (!mounted || busy) return;
      final request = ++generation;
      setState(() {
        busy = true;
        error = null;
        retryMessage = text;
        if (!retry) messages.add((user: true, text: text));
        venues.clear();
        query = null;
        nextPage = null;
        pageError = null;
        paging = false;
        input.clear();
      });
      revealLatest(whileBusy: true);
      try {
        final reply = await ref
            .read(aiAssistantProvider)
            .send(text, preferences);
        if (!mounted || request != generation) return;
        setState(() {
          preferences = reply.preferences;
          messages.add((user: false, text: reply.text));
          if (reply.ready) {
            final origin = ref.read(locationPointProvider);
            if (preferences['use_location'] == true && origin == null) {
              messages.add((
                user: false,
                text:
                    'حدد موقعك من «أبغى أغيّر الموقع» عشان أبحث حولك، أو اكتب المدينة والحي.',
              ));
            } else {
              query = reply.query(origin);
              nextPage = 1;
            }
          }
          busy = false;
          retryMessage = null;
        });
        if (reply.ready) await more();
        if (!reply.ready) revealLatest();
      } catch (e) {
        if (mounted && request == generation) {
          setState(() {
            busy = false;
            error = '$e';
          });
          revealLatest();
        }
      }
    });
  }

  Future<void> more() async {
    if (paging || nextPage == null || query == null) return;
    final request = generation, page = nextPage!, search = query!;
    setState(() {
      paging = true;
      pageError = null;
    });
    try {
      final result = await ref
          .read(venueRepositoryProvider)
          .searchPage(search, page: page, perPage: 5);
      if (!mounted || generation != request) return;
      setState(() {
        final ids = venues.map((v) => v.id).toSet();
        venues.addAll(result.items.where((v) => ids.add(v.id)));
        nextPage = result.nextPage;
        paging = false;
      });
    } catch (_) {
      if (mounted && generation == request) {
        setState(() {
          paging = false;
          pageError = 'تعذر تحميل الأماكن';
        });
      }
    }
  }

  Future<void> location() async {
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (_) => const _LocationSheet(),
    );
    if (!mounted || value == null) return;
    if (value == '__current') {
      await ref.read(locationProvider.notifier).locate();
      if (!mounted) return;
      if (ref.read(locationPointProvider) == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر تحديد موقعك. اكتب المدينة أو الحي.'),
          ),
        );
        return;
      }
      await send('غيّر الموقع إلى موقعي الحالي، وامسح اسم الحي السابق');
    } else {
      await send('غيّر موقع البحث إلى $value');
    }
  }

  Future<void> book(Venue venue) async {
    if (venue.bookingType == 'packages') {
      context.push('/places/${venue.id}/packages', extra: venue);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (_) => FractionallySizedBox(
        heightFactor: .9,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(venue.name, style: Theme.of(context).textTheme.titleLarge),
              const Text(
                'اختر التاريخ والوقت. السعر والتوفر حسب الفترة المختارة.',
              ),
              if (preferences['time'] != null)
                Text('الوقت المطلوب: ${preferences['time']} · بتوقيت الرياض'),
              PlaceTimeBooking(
                place: venue,
                initialDate: DateTime.tryParse('${preferences['date']}'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget bubble(bool user, String text) => Align(
    alignment: user
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.centerEnd,
    child: FractionallySizedBox(
      widthFactor: user ? .84 : .93,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: user ? AppColors.brand : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: user ? null : Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (!user)
              const Row(
                children: [
                  DesignAsset('ai_imgSparkles', size: 18),
                  SizedBox(width: 8),
                  Text(
                    'مساعد مضمار',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: user ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget reply(String label, VoidCallback tap) => OutlinedButton(
    onPressed: busy || paging ? null : tap,
    style: OutlinedButton.styleFrom(
      alignment: AlignmentDirectional.centerStart,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.line),
      minimumSize: const Size(double.infinity, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: PageHeading(
                  'مساعد مضمار',
                  subtitle: 'قلّي وش يهمك، وأنا أبحث لك.',
                ),
              ),
              IconButton(
                tooltip: 'محادثة جديدة',
                onPressed: busy || paging
                    ? null
                    : () {
                        setState(() {
                          ++generation;
                          input.clear();
                          messages.clear();
                          venues.clear();
                          preferences = {};
                          query = null;
                          nextPage = null;
                          error = null;
                          pageError = null;
                          retryMessage = null;
                        });
                      },
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              children: [
                if (messages.isEmpty) ...[
                  const Text(
                    'خلّنا نلقى مكانك المناسب',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  bubble(
                    false,
                    'أهلًا! قلّي عن المكان اللي في بالك. ابدأ بميزانيتك، موقعك، أو أهم المرافق اللي تحتاجها، وأسألك عن اللي ناقص.',
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'تقدر تبدأ مثلًا بـ',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  for (final starter in [
                    'نادي بالياسمين بحدود ٣٠٠ ريال شهريًا',
                    'أهم شيء عندي مسبح وساونا',
                    'أبغى أحجز ملعب بتاريخ ووقت محدد',
                  ]) ...[
                    reply(starter, () => send(starter)),
                    const SizedBox(height: 14),
                  ],
                  const Text(
                    'أو اكتب طلبك بطريقتك، ونكمّل سوا.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
                for (final message in messages) ...[
                  bubble(message.user, message.text),
                  const SizedBox(height: 14),
                ],
                if (busy || paging)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('أبحث وأراجع الخيارات…'),
                      ],
                    ),
                  ),
                if (error != null) ...[
                  Text(error!, semanticsLabel: 'تعذر إرسال الطلب: $error'),
                  reply(
                    'إعادة المحاولة',
                    () => send(retryMessage!, retry: true),
                  ),
                  TextButton(
                    onPressed: () => context.push('/search'),
                    child: const Text('البحث المباشر'),
                  ),
                ],
                if (query != null &&
                    !paging &&
                    pageError == null &&
                    venues.isEmpty) ...[
                  bubble(
                    false,
                    'ما لقيت تطابقًا ضمن الشروط الحالية. تقدر تعدّل الميزانية أو الموقع أو المرافق.',
                  ),
                  const SizedBox(height: 14),
                  reply(
                    'كل الأماكن',
                    () =>
                        send('امسح كل الشروط واعرض كل الأماكن بدون نطاق مسافة'),
                  ),
                ],
                if (query != null) ...[
                  const Text(
                    'النتائج حسب شروطك · التوفر والأسعار النهائية عند اختيار الحجز',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  for (final venue in venues) ...[
                    VenueCard(venue),
                    const SizedBox(height: 8),
                    reply(
                      venue.bookingType == 'packages'
                          ? 'عرض الباقات'
                          : 'اختيار التاريخ والوقت',
                      () => book(venue),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
                if (pageError != null) ...[
                  Text(pageError!),
                  reply('إعادة تحميل الأماكن', more),
                ],
                if (nextPage != null && !paging && pageError == null)
                  const Text('مرّر لعرض المزيد', textAlign: TextAlign.center),
                if (venues.length >= 2)
                  reply('قارنهم لي', () {
                    ref
                        .read(comparisonProvider.notifier)
                        .replace(venues.take(2).toList());
                    context.push('/compare');
                  }),
                if (messages.isNotEmpty && !busy) ...[
                  const SizedBox(height: 10),
                  reply(
                    'أرخص شوي',
                    () =>
                        send('أبغى خيارات أرخص مع الحفاظ على المرافق المطلوبة'),
                  ),
                  const SizedBox(height: 10),
                  reply('أبغى أغيّر الموقع', location),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      textInputAction: TextInputAction.send,
                      onSubmitted: send,
                      decoration: const InputDecoration(
                        hintText: 'اكتب اللي في بالك…',
                        counterText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'إرسال الرسالة',
                    onPressed: busy ? null : () => send(input.text),
                    icon: const DesignAsset('ai_imgChatSend', size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LocationSheet extends StatefulWidget {
  const _LocationSheet();
  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  final text = TextEditingController();
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(
            'وين تفضّل تتمرّن؟',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          TextField(
            controller: text,
            maxLength: 100,
            decoration: const InputDecoration(
              hintText: 'ابحث عن مدينة أو حي',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) Navigator.pop(context, v.trim());
            },
          ),
          FilledButton(
            onPressed: () {
              if (text.text.trim().isNotEmpty) {
                Navigator.pop(context, text.text.trim());
              }
            },
            child: const Text('البحث في هذا الموقع'),
          ),
          InformationRow(
            title: 'استخدم موقعي الحالي',
            detail: 'أماكن رياضية حولك، حسب المسافة اللي تختارها',
            onTap: () => Navigator.pop(context, '__current'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    ),
  );
}
