import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../../l10n/localization.dart';

enum AiSearchStage { interpreting, searching, loadingMore }

String _copy(BuildContext context, String ar, String en) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

class AiSearchFeedback extends StatefulWidget {
  const AiSearchFeedback({
    super.key,
    required this.stage,
    required this.refining,
    required this.onCancel,
  });
  final AiSearchStage stage;
  final bool refining;
  final VoidCallback onCancel;

  @override
  State<AiSearchFeedback> createState() => _AiSearchFeedbackState();
}

class _AiSearchFeedbackState extends State<AiSearchFeedback> {
  Timer? slowTimer, rotation;
  bool slow = false, motion = false;
  int phraseIndex = 0;

  @override
  void initState() {
    super.initState();
    slowTimer = Timer(const Duration(seconds: 12), () {
      if (mounted) setState(() => slow = true);
    });
  }

  void rotate() {
    rotation?.cancel();
    if (!motion) return;
    rotation = Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (mounted) setState(() => phraseIndex++);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    motion =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    rotate();
  }

  @override
  void didUpdateWidget(covariant AiSearchFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage != widget.stage ||
        oldWidget.refining != widget.refining) {
      phraseIndex = 0;
      rotate();
    }
  }

  @override
  void dispose() {
    slowTimer?.cancel();
    rotation?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phrases = switch (widget.stage) {
      AiSearchStage.interpreting => [
        _copy(context, 'دقايق، خلّيني أفكّر…', 'Give me a moment to think…'),
        _copy(
          context,
          'خلّيني أفهم وش يناسبك…',
          'Let me understand what suits you…',
        ),
        _copy(
          context,
          'قاعد أرتّب تفضيلاتك…',
          'Putting your preferences together…',
        ),
      ],
      AiSearchStage.searching => [
        _copy(
          context,
          'قاعد أشوف لك الخيارات…',
          'Looking through your options…',
        ),
        _copy(
          context,
          'أدور لك على مكان يناسبك…',
          'Finding a place that fits…',
        ),
        widget.refining
            ? _copy(
                context,
                'أعدّل الخيارات حسب طلبك…',
                'Updating the options for you…',
              )
            : _copy(
                context,
                'لحظات، أبحث حسب تفضيلاتك…',
                'Searching with your preferences…',
              ),
      ],
      AiSearchStage.loadingMore => [
        _copy(context, 'أشوف لك أماكن أكثر…', 'Finding more places for you…'),
        _copy(
          context,
          'أحمّل لك خيارات إضافية…',
          'Loading a few more options…',
        ),
      ],
    };
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FractionallySizedBox(
        widthFactor: .93,
        child: Container(
          key: const ValueKey('ai-search-feedback'),
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const DesignAsset('ai_imgSparkles', size: 18),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.mudmarAssistant,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AnimatedSize(
                duration: motion
                    ? const Duration(milliseconds: 160)
                    : Duration.zero,
                alignment: AlignmentDirectional.topStart,
                child: AiTypewriterText(
                  key: ValueKey(
                    '${widget.stage}-$phraseIndex-${Localizations.localeOf(context)}',
                  ),
                  text: phrases[phraseIndex % phrases.length],
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: AppColors.ink,
                  ),
                  animate: motion,
                  onComplete: () {},
                ),
              ),
              if (slow) ...[
                const SizedBox(height: 10),
                Text(
                  _copy(
                    context,
                    'أخذ البحث وقت أطول من المعتاد',
                    'This is taking longer than usual',
                  ),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: widget.onCancel,
                    child: Text(_copy(context, 'إلغاء البحث', 'Cancel search')),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Reserves the complete reply's layout and announces it once to screen readers.
/// Grapheme clusters keep Arabic diacritics and emoji intact while revealing.
class AiTypewriterText extends StatefulWidget {
  const AiTypewriterText({
    super.key,
    required this.text,
    required this.style,
    required this.animate,
    required this.onComplete,
  });
  final String text;
  final TextStyle style;
  final bool animate;
  final VoidCallback onComplete;

  @override
  State<AiTypewriterText> createState() => _AiTypewriterTextState();
}

class _AiTypewriterTextState extends State<AiTypewriterText>
    with SingleTickerProviderStateMixin {
  late final characters = widget.text.characters.toList();
  late final AnimationController reveal =
      AnimationController(
        vsync: this,
        duration: Duration(
          milliseconds: (characters.length * 22).clamp(300, 2400),
        ),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onComplete();
      });
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      reveal.value = 1;
      started = true;
    } else if (!started) {
      started = true;
      reveal.forward();
    }
  }

  @override
  void didUpdateWidget(covariant AiTypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate && reveal.value < 1) reveal.value = 1;
  }

  @override
  void dispose() {
    reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.text,
    liveRegion: true,
    onTap: () => reveal.value = 1,
    child: ExcludeSemantics(
      child: GestureDetector(
        onTap: () => reveal.value = 1,
        child: AnimatedBuilder(
          animation: reveal,
          builder: (context, child) {
            if (reveal.value == 1) {
              return Text(widget.text, style: widget.style);
            }
            final count = (characters.length * reveal.value).ceil();
            return Stack(
              children: [
                Opacity(
                  opacity: 0,
                  child: Text(widget.text, style: widget.style),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Text(
                      characters.take(count).join(),
                      style: widget.style,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
