import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/design/design_asset.dart';

class AiSparkles extends StatefulWidget {
  const AiSparkles({super.key});
  @override
  State<AiSparkles> createState() => _AiSparklesState();
}

class _AiSparklesState extends State<AiSparkles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: const DesignAsset('46_2274_imgIconAiSparklesLime', size: 70),
    builder: (context, child) {
      final wave = math.sin(_controller.value * math.pi * 2);
      return Transform.translate(
        offset: Offset(0, -3 * wave),
        child: Transform.rotate(
          angle: .045 * wave,
          child: Transform.scale(scale: 1 + .06 * wave, child: child),
        ),
      );
    },
  );
}
