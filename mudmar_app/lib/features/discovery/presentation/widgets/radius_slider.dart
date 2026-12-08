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
            const Text('نطاق البحث'),
            Text(
              '${arabicNumber(radius)} كم',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Slider(
          value: radius,
          min: 1,
          max: 30,
          divisions: 29,
          label: '${arabicNumber(radius)} كم',
          semanticFormatterCallback: (value) =>
              '${arabicNumber(value)} كيلومتر',
          onChanged: (value) => onChanged(value.roundToDouble()),
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text('١ كم'), Text('٣٠ كم')],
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
          child: const Text('تطبيق النطاق'),
        ),
      ],
    ),
  );
}
