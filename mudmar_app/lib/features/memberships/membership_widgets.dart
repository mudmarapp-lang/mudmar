import '../../l10n/localization.dart';
import 'package:flutter/material.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import '../discovery/presentation/widgets/place_widgets.dart';

class MembershipPage extends StatelessWidget {
  const MembershipPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.footer,
    this.onRefresh,
    this.navigation = false,
  });
  final String title, subtitle;
  final List<Widget> children;
  final Widget? footer;
  final Future<void> Function()? onRefresh;
  final bool navigation;
  @override
  Widget build(BuildContext context) => DiscoveryShell(
    navigation: navigation,
    child: Column(
      children: [
        PageHeading(title, subtitle: subtitle, bottomPadding: 14),
        Expanded(
          child: _refreshable(
            ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
                for (final child in children)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: child,
                  ),
              ],
            ),
          ),
        ),
        ?footer,
      ],
    ),
  );
  Widget _refreshable(Widget child) => onRefresh == null
      ? child
      : RefreshIndicator(onRefresh: onRefresh!, child: child);
}

class MembershipBox extends StatelessWidget {
  const MembershipBox({
    super.key,
    required this.child,
    this.soft = false,
    this.color,
    this.padding = 16,
  });
  final Widget child;
  final bool soft;
  final Color? color;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color ?? (soft ? AppColors.soft : Colors.white),
      border: soft || color != null ? null : Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(22),
    ),
    child: child,
  );
}

class MembershipSummary extends StatelessWidget {
  const MembershipSummary({
    super.key,
    required this.name,
    required this.detail,
    required this.meta,
    required this.photo,
  });
  final String name, detail, meta, photo;
  @override
  Widget build(BuildContext context) => MembershipBox(
    padding: 12,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 5,
            children: [
              DetailText(name, size: 17, bold: true),
              DetailText(detail, size: 12, color: AppColors.muted),
              DetailText(meta, size: 12, bold: true, color: AppColors.brand),
            ],
          ),
        ),
        const SizedBox(width: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(width: 76, height: 76, child: MembershipPhoto(photo)),
        ),
      ],
    ),
  );
}

class MembershipPhoto extends StatelessWidget {
  const MembershipPhoto(this.url, {super.key});
  final String url;
  @override
  Widget build(BuildContext context) => url.isEmpty
      ? ColoredBox(
          color: AppColors.soft,
          child: Center(
            child: Text(
              context.l10n.imageUnavailable,
              style: TextStyle(fontSize: 10),
            ),
          ),
        )
      : Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => ColoredBox(
            color: AppColors.soft,
            child: Center(
              child: Text(
                context.l10n.imageUnavailable,
                style: TextStyle(fontSize: 10),
              ),
            ),
          ),
        );
}

class MembershipNotice extends StatelessWidget {
  const MembershipNotice(
    this.title,
    this.detail, {
    super.key,
    this.soft = true,
  });
  final String title, detail;
  final bool soft;
  @override
  Widget build(BuildContext context) => MembershipBox(
    soft: soft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        DetailText(title, size: 17, bold: true, color: AppColors.brand),
        DetailText(detail, size: 13, color: AppColors.muted),
      ],
    ),
  );
}

class MembershipAction extends StatelessWidget {
  const MembershipAction(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: Text(label),
    ),
  );
}

class MembershipIcon extends StatelessWidget {
  const MembershipIcon(this.asset, {super.key, this.size = 22});
  final String asset;
  final double size;
  @override
  Widget build(BuildContext context) =>
      DesignAsset('membership_$asset', size: size);
}
