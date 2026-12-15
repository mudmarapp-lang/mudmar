import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'app_theme.dart';

/// Owner frames use a 20 px gutter, 40 px title row and a separate action dock.
class OwnerHeader extends StatelessWidget {
  const OwnerHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
  });
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ?leading,
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            if (MediaQuery.textScalerOf(context).scale(16) <= 22) ...actions,
          ],
        ),
        if (MediaQuery.textScalerOf(context).scale(16) > 22 &&
            actions.isNotEmpty)
          Wrap(spacing: 8, children: actions),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.muted,
            ),
          ),
        ],
      ],
    ),
  );
}

class OwnerActionDock extends StatelessWidget {
  const OwnerActionDock({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: child,
      ),
    ),
  );
}

class OwnerSurface extends StatelessWidget {
  const OwnerSurface({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
    this.radius = 16,
    this.border = true,
  });
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool border;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: border ? Border.all(color: AppColors.line) : null,
    ),
    child: child,
  );
}

class OwnerMenuRow extends StatelessWidget {
  const OwnerMenuRow({
    super.key,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing ??
                const OwnerDesignIcon('chevron', size: 18, directional: true),
          ],
        ),
      ),
    ),
  );
}

class OwnerValue extends StatelessWidget {
  const OwnerValue({super.key, required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => OwnerSurface(
    radius: 14,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class OwnerFeature extends StatelessWidget {
  const OwnerFeature({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
  });
  final String eyebrow, title, body;
  @override
  Widget build(BuildContext context) => OwnerSurface(
    color: AppColors.ink,
    radius: 22,
    border: false,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.lime,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            height: 1.45,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: const TextStyle(
            fontSize: 12,
            height: 1.45,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );
}

class OwnerFieldLabel extends StatelessWidget {
  const OwnerFieldLabel({super.key, required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          height: 1.45,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      ),
      const SizedBox(height: 8),
      child,
    ],
  );
}

class OwnerSkeletonList extends StatelessWidget {
  const OwnerSkeletonList({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 18),
        for (var i = 0; i < 3; i++) ...[
          OwnerSurface(
            radius: 18,
            border: false,
            padding: const EdgeInsets.all(18),
            child: SizedBox(
              height: 68,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.soft,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final fraction in [.7, 1.0, .48])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: FractionallySizedBox(
                              widthFactor: fraction,
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: AppColors.soft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
      ],
    ),
  );
}

/// Original shared Figma vector assets, mirrored only for directional controls.
class OwnerDesignIcon extends StatelessWidget {
  const OwnerDesignIcon(
    this.name, {
    super.key,
    this.size = 20,
    this.color = AppColors.brand,
    this.directional = false,
  });
  final String name;
  final double size;
  final Color color;
  final bool directional;
  @override
  Widget build(BuildContext context) {
    final icon = SvgPicture.asset(
      'assets/design/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
    return directional && Directionality.of(context) == TextDirection.ltr
        ? Transform.flip(flipX: true, child: icon)
        : icon;
  }
}
