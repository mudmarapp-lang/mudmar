import 'package:flutter/material.dart';
import '../../../../core/design/design_asset.dart';

class AiSparkles extends StatelessWidget {
  const AiSparkles({super.key});
  @override
  Widget build(BuildContext context) =>
      const DesignAsset('46_2274_imgIconAiSparklesLime', size: 70);
}

class AiGlow extends StatefulWidget {
  const AiGlow({super.key});
  @override
  State<AiGlow> createState() => _AiGlowState();
}

class _AiGlowState extends State<AiGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  late final Animation<double> _opacity = _controller
      .drive(CurveTween(curve: Curves.easeInOut))
      .drive(Tween<double>(begin: .55, end: .75));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    child: const RepaintBoundary(
      child: DesignAsset('46_2274_imgSoftLimeGlow', size: 190),
    ),
  );
}
