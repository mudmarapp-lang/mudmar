import 'package:flutter/material.dart';
import 'app_theme.dart';

/// A single animation drives all placeholders in a loading section. Stops for
/// reduced-motion accessibility settings and when the route is off-screen.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child, this.overlay = false});

  /// Sweep a translucent highlight over multicolored content.
  final bool overlay;
  final Widget child;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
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
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(2 - 4 * _controller.value, -.2),
          end: Alignment(4 - 4 * _controller.value, .2),
          colors: widget.overlay
              ? const [
                  Colors.transparent,
                  Color(0x33FFFFFF),
                  Colors.transparent,
                ]
              : const [AppColors.soft, Color(0xFFF8FBF4), AppColors.soft],
          stops: const [.1, .5, .9],
        ).createShader(bounds),
        child: child,
      ),
    );
  }
}

/// Keep the gaps transparent so the shimmer only paints the placeholder shapes.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock(
    this.height, {
    super.key,
    this.width,
    this.radius = 12,
    this.color = AppColors.soft,
  });
  final Color color;
  final double height, radius;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
    width: width ?? double.infinity,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class SkeletonRows extends StatelessWidget {
  const SkeletonRows({super.key, this.count = 3, this.thumbnail = false});
  final int count;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        for (var i = 0; i < count; i++)
          Row(
            spacing: 14,
            children: [
              if (thumbnail) const SkeletonBlock(68, width: 68, radius: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    FractionallySizedBox(
                      widthFactor: .62,
                      child: SkeletonBlock(17),
                    ),
                    SkeletonBlock(12),
                    FractionallySizedBox(
                      widthFactor: .4,
                      child: SkeletonBlock(12),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
