import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../providers/reviews_provider.dart';

class OwnerReplySheet extends ConsumerStatefulWidget {
  final String reviewId;

  const OwnerReplySheet({super.key, required this.reviewId});

  @override
  ConsumerState<OwnerReplySheet> createState() => _OwnerReplySheetState();
}

class _OwnerReplySheetState extends ConsumerState<OwnerReplySheet> {
  final _controller = TextEditingController();

  void _submit() async {
    final content = _controller.text.trim();
    if (content.isEmpty) return;

    await ref.read(ownerReviewActionProvider.notifier).replyToReview(widget.reviewId, content);

    if (mounted) {
      final state = ref.read(ownerReviewActionProvider);
      if (state.hasError) {
        SnackbarUtils.showError(context, tr('common.error'));
      } else {
        SnackbarUtils.showSuccess(context, tr('review.replySuccess'));
        ref.invalidate(ownerReviewsProvider);
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ownerReviewActionProvider);
    final isLoading = state.isLoading;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('review.ownerReply'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.cardBg,
              hintText: tr('owner.replyPlaceholder'),
              hintStyle: const TextStyle(color: AppColors.textMuted),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.black,
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                    )
                  : Text(tr('common.submit'), style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
