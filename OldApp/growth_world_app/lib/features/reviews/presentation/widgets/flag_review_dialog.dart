import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../providers/reviews_provider.dart';

class FlagReviewDialog extends ConsumerStatefulWidget {
  final String reviewId;

  const FlagReviewDialog({super.key, required this.reviewId});

  @override
  ConsumerState<FlagReviewDialog> createState() => _FlagReviewDialogState();
}

class _FlagReviewDialogState extends ConsumerState<FlagReviewDialog> {
  final _controller = TextEditingController();

  void _submit() async {
    final reason = _controller.text.trim();
    if (reason.isEmpty) return;

    await ref.read(ownerReviewActionProvider.notifier).flagReview(widget.reviewId, reason);

    if (mounted) {
      final state = ref.read(ownerReviewActionProvider);
      if (state.hasError) {
        SnackbarUtils.showError(context, tr('common.error'));
      } else {
        SnackbarUtils.showSuccess(context, tr('review.flagSuccess'));
        ref.invalidate(ownerReviewsProvider);
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ownerReviewActionProvider);
    final isLoading = state.isLoading;

    return AlertDialog(
      backgroundColor: AppColors.pageBg,
      title: Text(tr('common.report'), style: const TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr('review.flagReason'),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.cardBg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(tr('common.cancel'), style: const TextStyle(color: AppColors.textMuted)),
        ),
        ElevatedButton(
          onPressed: isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          child: isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(tr('common.submit')),
        ),
      ],
    );
  }
}
