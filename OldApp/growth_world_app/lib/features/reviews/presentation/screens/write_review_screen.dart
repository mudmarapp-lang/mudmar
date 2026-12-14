import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../data/models/create_review_request.dart';
import '../providers/reviews_provider.dart';
import '../../../../features/listings/presentation/controllers/listing_detail_controller.dart';
import 'package:dio/dio.dart';

class WriteReviewScreen extends ConsumerStatefulWidget {
  final String listingId;
  final String listingName;
  final String listingSlug;

  const WriteReviewScreen({
    super.key,
    required this.listingId,
    required this.listingName,
    required this.listingSlug,
  });

  @override
  ConsumerState<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends ConsumerState<WriteReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  DateTime _visitDate = DateTime.now();
  String _visitType = 'individual';

  double _overall = 5.0;
  double _staff = 5.0;
  double _cleanliness = 5.0;
  double _facilities = 5.0;
  double _value = 5.0;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final request = CreateReviewRequest(
      listingId: widget.listingId,
      overall: _overall,
      staff: _staff,
      cleanliness: _cleanliness,
      facilities: _facilities,
      value: _value,
      title: _titleController.text,
      content: _contentController.text,
      visitDate: _visitDate,
      visitType: _visitType,
    );

    await ref.read(createReviewProvider.notifier).submitReview(request);

    if (mounted) {
      final state = ref.read(createReviewProvider);
      if (state.hasError) {
        final err = state.error;
        if (err is DioException && err.response?.statusCode == 403) {
          SnackbarUtils.showError(context, tr('review.notSubscriber'));
        } else if (err is DioException && err.response?.statusCode == 409) {
          SnackbarUtils.showError(context, tr('reviews.duplicateReview'));
        } else {
          SnackbarUtils.showError(context, tr('common.error'));
        }
      } else {
        SnackbarUtils.showSuccess(context, tr('reviews.submitSuccess'));
        ref.invalidate(reviewsForListingProvider(widget.listingId));
        if (widget.listingSlug.isNotEmpty) {
          ref.invalidate(listingDetailControllerProvider(widget.listingSlug));
        }
        context.pop();
      }
    }
  }

  Widget _buildSlider(String label, double value, ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
            Text(value.toStringAsFixed(1), style: const TextStyle(color: AppColors.brand, fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: value,
          min: 1.0,
          max: 5.0,
          divisions: 4,
          activeColor: AppColors.brand,
          inactiveColor: Colors.white24,
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createReviewProvider);
    final isLoading = state.isLoading;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: Text(tr('review.writeReview'), style: AppTypography.text2xl),
        backgroundColor: AppColors.pageBg,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.listingName,
              style: AppTypography.textLg.copyWith(color: AppColors.brand, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Text(tr('listing.rating'), style: AppTypography.textLg.copyWith(color: Colors.white)),
            const SizedBox(height: 16),
            _buildSlider(tr('review.staff'), _staff, (v) => setState(() => _staff = v)),
            _buildSlider(tr('review.cleanliness'), _cleanliness, (v) => setState(() => _cleanliness = v)),
            _buildSlider(tr('review.facilities'), _facilities, (v) => setState(() => _facilities = v)),
            _buildSlider(tr('review.value'), _value, (v) => setState(() => _value = v)),
            _buildSlider(tr('reviews.overallLabel'), _overall, (v) => setState(() => _overall = v)),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: tr('reviews.reviewTitle'),
                labelStyle: const TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.cardBg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) => v!.isEmpty ? tr('validation.required') : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contentController,
              style: const TextStyle(color: Colors.white),
              maxLines: 4,
              decoration: InputDecoration(
                labelText: tr('reviews.reviewContent'),
                labelStyle: const TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.cardBg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) => v!.isEmpty ? tr('validation.required') : null,
            ),
            const SizedBox(height: 16),
            ListTile(
              tileColor: AppColors.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              title: Text(tr('review.visitDate'), style: const TextStyle(color: AppColors.textMuted)),
              subtitle: Text(DateFormat.yMMMd(context.locale.languageCode).format(_visitDate), style: const TextStyle(color: Colors.white)),
              trailing: const Icon(Icons.calendar_today, color: AppColors.brand),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _visitDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (date != null) setState(() => _visitDate = date);
              },
            ),
            const SizedBox(height: 16),
            Text(tr('reviews.visitType'), style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'individual', label: Text(tr('review.visitType.individual'))),
                ButtonSegment(value: 'group', label: Text(tr('review.visitType.group'))),
                ButtonSegment(value: 'family', label: Text(tr('review.visitType.family'))),
              ],
              selected: {_visitType},
              onSelectionChanged: (set) => setState(() => _visitType = set.first),
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.selected) ? AppColors.brand : AppColors.cardBg;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.selected) ? Colors.black : Colors.white;
                }),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: isLoading
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Text(tr('reviews.submitReview'), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
