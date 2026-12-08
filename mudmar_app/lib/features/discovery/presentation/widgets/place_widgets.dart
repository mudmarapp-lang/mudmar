import '../../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../core/design/design_asset.dart';

class PlaceIcon extends StatelessWidget {
  const PlaceIcon(this.name, {super.key, this.size = 20});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) =>
      DesignAsset('place_img$name', size: size);
}

class DetailCard extends StatelessWidget {
  const DetailCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.selected = false,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(
        color: selected ? AppColors.brand : AppColors.line,
        width: selected ? 2 : 1,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: padding,
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class DetailText extends StatelessWidget {
  const DetailText(
    this.text, {
    super.key,
    this.size = 14,
    this.bold = false,
    this.color = AppColors.ink,
    this.align,
  });
  final String text;
  final double size;
  final bool bold;
  final Color color;
  final TextAlign? align;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: TextStyle(
      fontSize: size,
      height: 1.5,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: color,
    ),
  );
}

class DetailAction extends StatelessWidget {
  const DetailAction(
    this.label, {
    super.key,
    required this.onTap,
    this.icon,
    this.primary = false,
    this.soft = false,
  });
  final String label;
  final VoidCallback? onTap;
  final String? icon;
  final bool primary, soft;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: Opacity(
      opacity: onTap == null ? .45 : 1,
      child: Material(
        color: primary
            ? AppColors.brand
            : soft
            ? AppColors.soft
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    PlaceIcon(icon!, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: DetailText(
                      label,
                      bold: true,
                      size: 13,
                      color: primary ? Colors.white : AppColors.brand,
                      align: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class DetailSection extends StatelessWidget {
  const DetailSection(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: DetailText(title, size: 20, bold: true)),
      if (action != null)
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 30),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: onTap,
          child: DetailText(
            action!,
            size: 12,
            bold: true,
            color: AppColors.brand,
          ),
        ),
    ],
  );
}

class PlaceImage extends StatelessWidget {
  const PlaceImage(this.url, {super.key, this.fit = BoxFit.cover});
  final String url;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => url.isEmpty
      ? const ColoredBox(
          color: AppColors.soft,
          child: Center(
            child: Icon(
              Icons.image_not_supported_outlined,
              color: AppColors.muted,
            ),
          ),
        )
      : url.startsWith('assets/')
      ? Image.asset(url, fit: fit)
      : Image.network(
          url,
          fit: fit,
          errorBuilder: (_, _, _) => const ColoredBox(
            color: AppColors.soft,
            child: Center(
              child: Icon(Icons.broken_image_outlined, color: AppColors.muted),
            ),
          ),
        );
}

class DetailFeedback extends StatelessWidget {
  const DetailFeedback(this.message, {super.key, this.retry});
  final String message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DetailText(message, color: AppColors.muted, align: TextAlign.center),
        if (retry != null)
          TextButton(onPressed: retry, child: Text(context.l10n.tryAgain)),
      ],
    ),
  );
}
