import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/core/design/design_asset.dart';

void main() {
  const directional = [
    '4_43_imgIconArrowRight',
    '4_6_imgIconChevronLeft',
    '4_16_imgIconChevronLeft',
    '46_2274_imgIconChevronLeft',
    '7_837_imgIconChevronLeft',
    '25_1327_imgIconDiscoverChevron',
  ];
  for (final direction in TextDirection.values) {
    testWidgets(
      'navigation icons follow $direction; ordinary icons keep orientation',
      (tester) async {
        for (final name in [
          ...directional,
          '4_6_imgIconMapPin',
          '4_37_imgIconGitCompareArrows',
        ]) {
          await tester.pumpWidget(
            Directionality(
              textDirection: direction,
              child: Center(child: DesignAsset(name)),
            ),
          );
          final svg = find.byType(SvgPicture);
          final transforms = tester.widgetList<Transform>(
            find.ancestor(of: svg, matching: find.byType(Transform)),
          );
          final mirrored = transforms.any(
            (widget) => widget.transform.entry(0, 0) < 0,
          );
          expect(
            mirrored,
            direction == TextDirection.ltr && directional.contains(name),
            reason: name,
          );
        }
      },
    );
  }
}
