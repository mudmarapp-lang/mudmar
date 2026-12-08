import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Keeps Figma SVGs intact and gives each design slot explicit geometry.
class DesignAsset extends StatelessWidget {
  // These Figma assets are authored for RTL: forward points left, back right.
  static const _directionalAssets = {
    'profile_imgIconChevronLeft',
    '4_43_imgIconArrowRight',
    'place_imgIconArrowRight',
    'place_imgIconChevronLeft',
    '4_6_imgIconChevronLeft',
    '4_16_imgIconChevronLeft',
    '46_2274_imgIconChevronLeft',
    '7_837_imgIconChevronLeft',
    '25_1327_imgIconDiscoverChevron',
  };

  const DesignAsset(
    this.name, {
    super.key,
    this.size = 24,
    this.width,
    this.height,
  });
  final String name;
  final double size;
  final double? width, height;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.flip(
      flipX:
          _directionalAssets.contains(name) &&
          Directionality.of(context) == TextDirection.ltr,
      child: SvgPicture.asset(
        'assets/design/$name.svg',
        width: width ?? size,
        height: height ?? size,
        fit: BoxFit.contain,
      ),
    ),
  );
}
