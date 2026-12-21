import '../../core/design/shimmer.dart';
import '../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../auth/auth_sheet.dart';
import '../discovery/domain/venue.dart';
import '../discovery/domain/place_details.dart';
import '../discovery/presentation/place_support_screens.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import 'review_repository.dart';

String reviewDate(String? value, AppLocalizations l10n) {
  final date = DateTime.tryParse(value ?? '');
  return date == null ? '' : formatDate(date, l10n.localeName, 'd MMMM y');
}

void reviewMessage(BuildContext context, Object message) =>
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$message')));

class ReviewsScreen extends ConsumerStatefulWidget {
  const ReviewsScreen({super.key, required this.placeId});
  final String placeId;
  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  late DetailFeed<Map<String, dynamic>> _feed;
  Map<String, dynamic>? _summary;
  @override
  void initState() {
    super.initState();
    _createFeed();
  }

  void _createFeed() {
    _feed = DetailFeed((page) async {
      final data = await ref
          .read(reviewRepositoryProvider)
          .reviews(widget.placeId, page);
      _summary = data['summary'] as Map<String, dynamic>;
      return DetailPage(
        (data['data'] as List).cast<Map<String, dynamic>>(),
        data['total'] as int,
        data['next_page_url'] == null
            ? null
            : (data['current_page'] as int) + 1,
      );
    });
    _feed.more();
  }

  @override
  void dispose() {
    _feed.dispose();
    super.dispose();
  }

  void _write() => requireAuth(context, () async {
    await context.push(
      '/places/${widget.placeId}/reviews/write',
      extra: _summary?['name'],
    );
    if (!mounted) return;
    setState(() {
      _feed.dispose();
      _summary = null;
      _createFeed();
    });
  });
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _feed,
    builder: (context, _) => DiscoveryShell(
      child: Column(
        children: [
          PageHeading(
            context.l10n.venueReviews,
            subtitle: _summary != null && _feed.total > 0
                ? _summary!['name'] as String
                : context.l10n.everyExperienceMakesADifference,
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (event) {
                if (event is ScrollUpdateNotification &&
                    event.metrics.extentAfter < 240 &&
                    !_feed.failed) {
                  _feed.more();
                }
                return false;
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  if (_summary != null && _feed.total == 0) ...[
                    const SizedBox(height: 50),
                    const ReviewMessageCard(success: false),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _write,
                      child: Text(context.l10n.writeTheFirstReview),
                    ),
                  ] else if (_summary != null) ...[
                    _RatingSummary(_summary!),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _write,
                      child: Text(context.l10n.writeAReview),
                    ),
                    const SizedBox(height: 14),
                    DetailText(
                      context.l10n.membersExperiences,
                      size: 17,
                      bold: true,
                    ),
                    const SizedBox(height: 14),
                    for (final review in _feed.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _ReviewCard(review: review),
                      ),
                  ],
                  if (_feed.loading)
                    Column(
                      spacing: 20,
                      children: [
                        if (_summary == null)
                          const Shimmer(child: SkeletonBlock(164)),
                        SkeletonRows(count: _feed.items.isEmpty ? 3 : 1),
                      ],
                    ),
                  if (_feed.failed)
                    DetailFeedback(
                      context.l10n.unableToLoadReviews,
                      retry: _feed.more,
                    ),
                  if (!_feed.loading && !_feed.failed && _feed.nextPage != null)
                    TextButton(
                      onPressed: _feed.more,
                      child: Text(context.l10n.showMore),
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

class _RatingSummary extends StatelessWidget {
  const _RatingSummary(this.data);
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) {
    final counts = data['distribution'] as Map<String, dynamic>;
    final maxCount = counts.values.fold<int>(
      1,
      (a, b) => (b as num).toInt() > a ? b.toInt() : a,
    );
    return Container(
      height: 162,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        textDirection: TextDirection.ltr,
        children: [
          SizedBox(
            width: 80,
            child: Column(
              children: [
                Text(
                  data['rating'] == null
                      ? '—'
                      : formatNumber(
                          (data['rating'] as num).toDouble(),
                          context.l10n.localeName,
                        ),
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand,
                  ),
                ),
                Text(
                  context.l10n.outOf2,
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const Spacer(),
                Text(
                  context.l10n.reviews(
                    (formatNumber(
                      data['count'] as num,
                      context.l10n.localeName,
                    )).toString(),
                    data['count'] as num,
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var score = 5; score >= 1; score--)
                  Row(
                    textDirection: TextDirection.ltr,
                    children: [
                      SizedBox(
                        width: 26,
                        child: Text(
                          formatNumber(
                            (counts['$score'] as num?) ?? 0,
                            context.l10n.localeName,
                          ),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value:
                                  ((counts['$score'] as num?) ?? 0) / maxCount,
                              minHeight: 6,
                              backgroundColor: Colors.white,
                              color: AppColors.brand,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 20,
                        child: Text(
                          formatNumber(score, context.l10n.localeName),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.brand,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});
  final Map<String, dynamic> review;
  @override
  Widget build(BuildContext context) => DetailCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Row(
          children: [
            Expanded(child: DetailText(review['name'] as String, bold: true)),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
              ),
              onPressed: () => requireAuth(
                context,
                () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: AppColors.paper,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  builder: (_) => ReportReviewSheet(id: '${review['id']}'),
                ),
              ),
              child: DetailText(
                context.l10n.report,
                size: 11,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: DetailText(
                '${reviewDate(review['visit_date'] as String? ?? review['created_at'] as String?, context.l10n)}${review['visit_type'] == null ? '' : context.l10n.visitTypeSuffix(visitLabels(context.l10n)[review['visit_type']] ?? '')}',
                size: 11,
                color: AppColors.muted,
              ),
            ),
            DetailText(
              context.l10n.outOf(
                (formatNumber(
                  review['rating'] as num,
                  context.l10n.localeName,
                )).toString(),
              ),
              bold: true,
              size: 12,
              color: AppColors.brand,
            ),
          ],
        ),
        if (review['title'] != null)
          DetailText(review['title'] as String, bold: true, size: 15),
        DetailText(
          review['comment'] as String,
          size: 13,
          color: AppColors.muted,
        ),
        if (review['reply'] != null)
          DetailCard(
            color: AppColors.soft,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                DetailText(
                  context.l10n.venueResponse,
                  bold: true,
                  size: 12,
                  color: AppColors.brand,
                ),
                DetailText(
                  review['reply'] as String,
                  size: 12,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

Map<String, String> visitLabels(AppLocalizations l10n) => {
  'individual': l10n.solo,
  'group': l10n.group,
  'family': l10n.family2,
};
Map<String, String> ratingLabels(AppLocalizations l10n) => {
  'overall': l10n.overallExperience,
  'staff': l10n.staff,
  'cleanliness': l10n.cleanliness,
  'facilities': l10n.facilities,
  'value': l10n.valueForMoney,
};

class WriteReviewScreen extends ConsumerStatefulWidget {
  const WriteReviewScreen({super.key, required this.placeId, this.placeName});
  final String placeId;
  final String? placeName;
  @override
  ConsumerState<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends ConsumerState<WriteReviewScreen> {
  late final DetailFeed<Map<String, dynamic>> _bookings;
  Map<String, dynamic>? _booking;
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(), _comment = TextEditingController();
  final _ratings = {
    for (final key in const [
      'overall',
      'staff',
      'cleanliness',
      'facilities',
      'value',
    ])
      key: 0,
  };
  String _visitType = 'individual';
  DateTime? _visitDate;
  bool _saving = false, _success = false;
  @override
  void initState() {
    super.initState();
    _bookings = DetailFeed(
      (page) =>
          ref.read(reviewRepositoryProvider).bookings(widget.placeId, page),
    );
    _bookings.more();
  }

  @override
  void dispose() {
    _bookings.dispose();
    _title.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_ratings.values.any((score) => score == 0)) {
      reviewMessage(context, context.l10n.chooseARatingForEveryCategory);
      return;
    }
    if (_visitDate == null) {
      reviewMessage(context, context.l10n.chooseYourVisitDate);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(reviewRepositoryProvider).submit('${_booking!['id']}', {
        'ratings': _ratings,
        'title': _title.text.trim(),
        'comment': _comment.text.trim(),
        'visit_type': _visitType,
        'visit_date': DateFormat('yyyy-MM-dd').format(_visitDate!),
      });
      if (mounted) setState(() => _success = true);
    } catch (error) {
      if (mounted) reviewMessage(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _date() async {
    final created = DateTime.parse(
      _booking!['created_at'] as String,
    ).toUtc().add(const Duration(hours: 3));
    final now = DateTime.now().toUtc().add(const Duration(hours: 3));
    final date = await showDatePicker(
      context: context,
      initialDate: _visitDate ?? now,
      firstDate: DateTime(created.year, created.month, created.day),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (date != null && mounted) setState(() => _visitDate = date);
  }

  @override
  Widget build(BuildContext context) {
    if (_success) {
      return DiscoveryShell(
        navigation: false,
        child: Column(
          children: [
            PageHeading(
              context.l10n.weVeReceivedYourReview,
              subtitle: context.l10n.thanksForSharingYourExperience,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 50, 24, 24),
                children: [
                  const ReviewMessageCard(success: true),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () =>
                        context.go('/places/${widget.placeId}/reviews'),
                    child: Text(context.l10n.backToReviews),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageHeading(
              context.l10n.shareYourExperience,
              subtitle: context.l10n.yourOpinionHelpsOthersChoose,
            ),
            Expanded(
              child: _booking == null
                  ? ListenableBuilder(
                      listenable: _bookings,
                      builder: (context, _) => DetailFeedList(
                        feed: _bookings,
                        empty: context
                            .l10n
                            .noCompletedBookingsAvailableToReviewYou,
                        header: Padding(
                          padding: EdgeInsets.only(bottom: 14),
                          child: DetailText(
                            context.l10n.chooseTheBookingYouDLikeTo,
                            bold: true,
                          ),
                        ),
                        itemBuilder: (booking) => DetailCard(
                          onTap: () => setState(() {
                            _booking = booking;
                            final now = DateTime.now().toUtc().add(
                              const Duration(hours: 3),
                            );
                            final start = DateTime.tryParse(
                              booking['slot_booking']?['starts_at']
                                      as String? ??
                                  '',
                            );
                            final local = start?.toUtc().add(
                              const Duration(hours: 3),
                            );
                            _visitDate = local != null && !local.isAfter(now)
                                ? DateTime(local.year, local.month, local.day)
                                : DateTime(now.year, now.month, now.day);
                          }),
                          child: DetailText(
                            context.l10n.booking2(
                              (formatNumber(
                                booking['id'] as num,
                                context.l10n.localeName,
                              )).toString(),
                              (reviewDate(
                                booking['slot_booking']?['starts_at']
                                        as String? ??
                                    booking['created_at'] as String?,
                                context.l10n,
                              )).toString(),
                            ),
                            bold: true,
                          ),
                        ),
                      ),
                    )
                  : Form(
                      key: _form,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        children: [
                          DetailText(
                            widget.placeName ??
                                context.l10n.reviewBooking(
                                  (formatNumber(
                                    _booking!['id'] as num,
                                    context.l10n.localeName,
                                  )).toString(),
                                ),
                            bold: true,
                            color: AppColors.brand,
                            size: 15,
                          ),
                          const SizedBox(height: 14),
                          for (final entry in ratingLabels(
                            context.l10n,
                          ).entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _RatingRow(
                                label: entry.value,
                                score: _ratings[entry.key]!,
                                onChanged: (value) =>
                                    setState(() => _ratings[entry.key] = value),
                              ),
                            ),
                          const SizedBox(height: 6),
                          _ReviewField(
                            controller: _title,
                            maxLength: 120,
                            label: context.l10n.reviewTitle,
                            hint: context.l10n.anExperienceWorthRepeating,
                            validator: (value) => (value ?? '').trim().isEmpty
                                ? context.l10n.addATitleForYourReview
                                : null,
                          ),
                          const SizedBox(height: 14),
                          _ReviewField(
                            controller: _comment,
                            maxLines: 2,
                            maxLength: 2000,
                            label: context.l10n.yourExperience,
                            hint: context.l10n.whatDidYouLikeWhatCouldBe,
                            validator: (value) => (value ?? '').trim().isEmpty
                                ? context.l10n.describeYourExperience
                                : null,
                          ),
                          const SizedBox(height: 14),
                          DetailCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 7,
                            ),
                            onTap: _date,
                            child: Row(
                              children: [
                                const DesignAsset('review_clock', size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      DetailText(
                                        context.l10n.visitDate,
                                        size: 11,
                                        color: AppColors.muted,
                                      ),
                                      DetailText(
                                        _visitDate == null
                                            ? context.l10n.chooseDate
                                            : reviewDate(
                                                _visitDate!.toIso8601String(),
                                                context.l10n,
                                              ),
                                        bold: true,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          DetailText(context.l10n.visitType, bold: true),
                          const SizedBox(height: 10),
                          Row(
                            spacing: 12,
                            children: [
                              for (final entry in visitLabels(
                                context.l10n,
                              ).entries)
                                Expanded(
                                  child: ChoiceChip(
                                    label: SizedBox(
                                      width: double.infinity,
                                      child: Text(
                                        entry.value,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    selected: _visitType == entry.key,
                                    showCheckmark: false,
                                    selectedColor: AppColors.brand,
                                    backgroundColor: Colors.white,
                                    labelStyle: TextStyle(
                                      color: _visitType == entry.key
                                          ? Colors.white
                                          : AppColors.brand,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    side: BorderSide.none,
                                    shape: const StadiumBorder(),
                                    onSelected: (_) =>
                                        setState(() => _visitType = entry.key),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _booking == null
          ? null
          : Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
              child: SafeArea(
                top: false,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(
                    _saving ? context.l10n.sending : context.l10n.submitReview,
                  ),
                ),
              ),
            ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.label,
    required this.score,
    required this.onChanged,
  });
  final String label;
  final int score;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DetailText(label, bold: true),
              DetailText(
                context.l10n.outOf(
                  (formatNumber(score, context.l10n.localeName)).toString(),
                ),
                size: 11,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
        Row(
          textDirection: TextDirection.ltr,
          children: [
            for (var value = 1; value <= 5; value++)
              Semantics(
                button: true,
                selected: score == value,
                label: context.l10n.outOf3(
                  (label).toString(),
                  (value).toString(),
                ),
                child: InkWell(
                  onTap: () => onChanged(value),
                  child: SizedBox(
                    width: 28,
                    height: 40,
                    child: Center(
                      child: DesignAsset(
                        value <= score
                            ? 'review_star_filled'
                            : 'review_star_empty',
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class ReviewMessageCard extends StatelessWidget {
  const ReviewMessageCard({super.key, required this.success});
  final bool success;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(16, 28, 16, success ? 20 : 36),
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        SizedBox(
          width: 88,
          height: 88,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const DesignAsset('review_circle', size: 88),
              DesignAsset(success ? 'review_check' : 'review_star', size: 44),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          success
              ? context.l10n.yourExperienceHelpsOthers
              : context.l10n.beTheFirstToShareYourExperience,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: success ? AppColors.brand : AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          success
              ? context.l10n.thankYouForYourTimeNyourReview
              : context.l10n.noReviewsForThisVenueYetNyour,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            height: 24 / 14,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );
}

class ReportReviewSheet extends ConsumerStatefulWidget {
  const ReportReviewSheet({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ReportReviewSheet> createState() => _ReportReviewSheetState();
}

class _ReportReviewSheetState extends ConsumerState<ReportReviewSheet> {
  final _details = TextEditingController();
  String _reason = 'inappropriate';
  bool _saving = false;
  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(reviewRepositoryProvider)
          .report(widget.id, _reason, _details.text.trim());
      if (mounted) {
        reviewMessage(context, context.l10n.reportSentThankYou);
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) reviewMessage(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DetailText(
                    context.l10n.reportAReview,
                    bold: true,
                    size: 22,
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.close,
                  style: IconButton.styleFrom(backgroundColor: Colors.white),
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: const DesignAsset('review_close', size: 16),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (final entry in {
              'inappropriate': [
                context.l10n.inappropriateContent,
                context.l10n.offensiveLanguageOrContentThatDoesnT,
              ],
              'misleading': [
                context.l10n.misleadingInformation,
                context.l10n.incorrectInformationOrAnExperienceThatIsn,
              ],
              'spam': [
                context.l10n.advertisingOrRepeatedContent,
                context.l10n.promotionalContentOrContentUnrelatedToThe,
              ],
            }.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DetailCard(
                  selected: _reason == entry.key,
                  color: _reason == entry.key ? AppColors.soft : Colors.white,
                  padding: const EdgeInsets.all(14),
                  onTap: _saving
                      ? null
                      : () => setState(() => _reason = entry.key),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            DetailText(entry.value[0], size: 15, bold: true),
                            DetailText(
                              entry.value[1],
                              size: 11,
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            DesignAsset(
                              _reason == entry.key
                                  ? 'review_radio_selected'
                                  : 'review_radio',
                              size: 24,
                            ),
                            if (_reason == entry.key)
                              const DesignAsset('review_radio_dot', size: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            _ReviewField(
              controller: _details,
              maxLength: 2000,
              label: context.l10n.additionalDetailsOptional,
              hint: context.l10n.tellUsMore,
            ),
            const SizedBox(height: 28),
            DetailText(
              context.l10n.yourReportIsConfidentialYourIdentityWon,
              size: 12,
              color: AppColors.muted,
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(
                _saving ? context.l10n.sending : context.l10n.submitReport,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReviewField extends StatelessWidget {
  const _ReviewField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.maxLength,
    this.maxLines = 1,
    this.validator,
  });
  final TextEditingController controller;
  final String label, hint;
  final int maxLength, maxLines;
  final String? Function(String?)? validator;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DetailText(label, size: 11, color: AppColors.muted),
        TextFormField(
          controller: controller,
          maxLength: maxLength,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(fontSize: 15, height: 1.5),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
            counterText: '',
            isDense: true,
            filled: false,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
          ),
        ),
      ],
    ),
  );
}
