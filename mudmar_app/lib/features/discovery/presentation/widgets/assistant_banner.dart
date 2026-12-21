import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/design/app_theme.dart';
import '../../../../core/design/design_asset.dart';
import '../../../../l10n/localization.dart';

class AssistantBanner extends StatefulWidget {
  const AssistantBanner({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  State<AssistantBanner> createState() => _AssistantBannerState();
}

class _AssistantBannerState extends State<AssistantBanner>
    with SingleTickerProviderStateMixin {
  late final _cycle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..addListener(_updatePrompt);
  int _prompt = 0;

  void _updatePrompt() {
    final next = (_cycle.value * 4).floor() % 4;
    if (next != _prompt) setState(() => _prompt = next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _cycle.reset();
    } else if (!_cycle.isAnimating) {
      _cycle.repeat();
    }
  }

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = context.l10n;
    final prompt = [
      copy.aiBannerHint,
      copy.aiBannerPadel,
      copy.aiBannerGym,
      copy.aiBannerActivity,
    ][_prompt];
    return Semantics(
      button: true,
      label: '${copy.aiBannerLabel}. ${copy.aiBannerTitle}',
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Material(
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.bottomEnd,
              end: AlignmentDirectional.topStart,
              colors: [Color(0xff052d26), Color(0xff105343)],
            ),
          ),
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const DesignAsset(
                                  '46_2274_imgIconAiSparklesLime',
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    copy.aiBannerLabel,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.lime,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              copy.aiBannerTitle,
                              style: const TextStyle(
                                fontSize: 21,
                                height: 1.4,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      _Orb(cycle: _cycle),
                    ],
                  ),
                  Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsetsDirectional.fromSTEB(15, 5, 5, 5),
                    decoration: BoxDecoration(
                      color: const Color(0x1affffff),
                      border: Border.all(color: const Color(0x50ffffff)),
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 350),
                            layoutBuilder: (current, previous) => Stack(
                              alignment: AlignmentDirectional.centerStart,
                              children: [...previous, ?current],
                            ),
                            child: Text(
                              prompt,
                              key: ValueKey(prompt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.lime,
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.ink,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.cycle});
  final Animation<double> cycle;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: cycle,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const RadialGradient(
          colors: [Colors.white, Colors.transparent],
          stops: [.76, 1],
        ).createShader(bounds),
        child: Image.asset(
          'assets/design/ai_orb.webp',
          width: 80,
          height: 80,
          color: const Color(0xff103f2b),
          colorBlendMode: BlendMode.screen,
        ),
      ),
      builder: (context, child) {
        final pulse = (1 - math.cos(cycle.value * 8 * math.pi)) / 2;
        return DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.lime.withValues(alpha: .13 + .12 * pulse),
                blurRadius: 26,
                spreadRadius: -6,
              ),
            ],
          ),
          child: Transform.rotate(
            angle: cycle.value * 2 * math.pi,
            child: child,
          ),
        );
      },
    ),
  );
}
