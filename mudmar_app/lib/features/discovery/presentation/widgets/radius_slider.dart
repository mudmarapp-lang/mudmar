import '../../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import '../../domain/venue.dart';

class RadiusSlider extends StatelessWidget {
  const RadiusSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.maxRadius = maxSearchRadiusKm,
  });
  final double maxRadius;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final radius = value.clamp(1.0, maxRadius).toDouble();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.l10n.searchRadius),
            Text(
              context.l10n.km2(
                (formatNumber(radius, context.l10n.localeName)).toString(),
              ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Slider(
          value: radius,
          min: 1,
          max: maxRadius,
          divisions: maxRadius.toInt() - 1,
          label: context.l10n.km2(
            (formatNumber(radius, context.l10n.localeName)).toString(),
          ),
          semanticFormatterCallback: (value) => context.l10n.kilometres(
            (formatNumber(value, context.l10n.localeName)).toString(),
          ),
          onChanged: (value) => onChanged(value.roundToDouble()),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.l10n.km4),
            Text(
              context.l10n.km2(
                formatNumber(maxRadius, context.l10n.localeName),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<double?> showRadiusPicker(
  BuildContext context,
  double initialRadius, {
  double maxRadius = maxSearchRadiusKm,
}) => showModalBottomSheet<double>(
  context: context,
  useSafeArea: true,
  builder: (_) =>
      _RadiusSheet(initialRadius: initialRadius, maxRadius: maxRadius),
);

class _RadiusSheet extends StatefulWidget {
  const _RadiusSheet({required this.initialRadius, required this.maxRadius});
  final double maxRadius;
  final double initialRadius;
  @override
  State<_RadiusSheet> createState() => _RadiusSheetState();
}

class _RadiusSheetState extends State<_RadiusSheet> {
  late double radius = widget.initialRadius
      .clamp(1.0, widget.maxRadius)
      .toDouble();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RadiusSlider(
          value: radius,
          maxRadius: widget.maxRadius,
          onChanged: (value) => setState(() => radius = value),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.pop(context, radius),
          child: Text(context.l10n.applyRadius),
        ),
      ],
    ),
  );
}
