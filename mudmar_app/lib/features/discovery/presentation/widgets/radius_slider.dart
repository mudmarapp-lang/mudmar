import '../../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import '../../domain/venue.dart';

class RadiusSlider extends StatelessWidget {
  const RadiusSlider({super.key, required this.value, required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final radius = value.clamp(1.0, 30.0).toDouble();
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
          max: 30,
          divisions: 29,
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
          children: [Text(context.l10n.km4), Text(context.l10n.km5)],
        ),
      ],
    );
  }
}

Future<double?> showRadiusPicker(BuildContext context, double initialRadius) =>
    showModalBottomSheet<double>(
      context: context,
      useSafeArea: true,
      builder: (_) => _RadiusSheet(initialRadius: initialRadius),
    );

class _RadiusSheet extends StatefulWidget {
  const _RadiusSheet({required this.initialRadius});
  final double initialRadius;
  @override
  State<_RadiusSheet> createState() => _RadiusSheetState();
}

class _RadiusSheetState extends State<_RadiusSheet> {
  late double radius = widget.initialRadius.clamp(1.0, 30.0).toDouble();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RadiusSlider(
          value: radius,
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
