import '../../l10n/localization.dart';
import 'online_payment.dart';
import 'package:flutter/material.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/shimmer.dart';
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
    this.meta,
    required this.photo,
    this.footer,
  });
  final Widget? footer;
  final String name, detail, photo;
  final String? meta;
  @override
  Widget build(BuildContext context) => MembershipBox(
    padding: 12,
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5,
                children: [
                  DetailText(name, size: 17, bold: true),
                  DetailText(detail, size: 12, color: AppColors.muted),
                  if (meta != null)
                    DetailText(
                      meta!,
                      size: 12,
                      bold: true,
                      color: AppColors.brand,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 76,
                height: 76,
                child: MembershipPhoto(photo),
              ),
            ),
          ],
        ),
        if (footer != null) ...[
          const Divider(height: 26, color: AppColors.line),
          footer!,
        ],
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

class BookingsShimmer extends StatelessWidget {
  const BookingsShimmer({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Shimmer(
      child: Column(
        spacing: 14,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ColoredBox(
                    color: AppColors.soft,
                    child: SizedBox(height: 98),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        _line(160, 14),
                        _line(210, 11),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [_line(80, 22), _line(100, 12)],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _line(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

class BookingDetailsShimmer extends StatelessWidget {
  const BookingDetailsShimmer({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Shimmer(
      child: Column(
        spacing: 14,
        children: [
          MembershipBox(
            soft: true,
            padding: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 18,
              children: const [
                _BookingSkeletonBlock(width: 90, height: 14),
                _BookingSkeletonBlock(width: 180, height: 26),
                _BookingSkeletonBlock(height: 13),
                _BookingSkeletonBlock(width: 140, height: 16),
              ],
            ),
          ),
          MembershipBox(
            padding: 12,
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: const [
                      _BookingSkeletonBlock(width: 160, height: 18),
                      _BookingSkeletonBlock(width: 120, height: 13),
                    ],
                  ),
                ),
                const _BookingSkeletonBlock(width: 76, height: 76),
              ],
            ),
          ),
          for (var i = 0; i < 2; i++)
            MembershipBox(
              padding: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 20,
                children: const [
                  _BookingSkeletonBlock(width: 130, height: 18),
                  _BookingSkeletonBlock(height: 14),
                  _BookingSkeletonBlock(height: 14),
                  _BookingSkeletonBlock(width: 180, height: 14),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class BookingPassShimmer extends StatelessWidget {
  const BookingPassShimmer({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Shimmer(
      child: Column(
        spacing: 16,
        children: [
          _BookingSkeletonBlock(width: 100, height: 14),
          _BookingSkeletonBlock(width: 200, height: 200),
          _BookingSkeletonBlock(width: 140, height: 20),
          _BookingSkeletonBlock(width: 180, height: 12),
        ],
      ),
    ),
  );
}

class _BookingSkeletonBlock extends StatelessWidget {
  const _BookingSkeletonBlock({this.width, required this.height});
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width ?? double.infinity,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.line,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}

class CheckoutShimmer extends StatelessWidget {
  const CheckoutShimmer({super.key, required this.count});
  const CheckoutShimmer.button({super.key}) : count = 0;
  final int count;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: count == 0
        ? Container(
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(20),
            ),
          )
        : Column(
            spacing: 14,
            children: [
              for (var i = 0; i < count; i++)
                Container(
                  height: i == 0 ? 86 : 78,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
            ],
          ),
  );
}

class CheckoutOption extends StatelessWidget {
  const CheckoutOption({
    super.key,
    required this.method,
    required this.selected,
    required this.onTap,
    this.whatsappAvailable = false,
  });

  final String method;
  final bool selected, whatsappAvailable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = switch (method) {
      'online' => l.payOnline,
      'whatsapp' => l.viaWhatsapp,
      _ => l.payOnArrival,
    };
    final unavailable = method == 'whatsapp' && !whatsappAvailable;
    final subtitle = switch (method) {
      'whatsapp' =>
        unavailable
            ? l.whatsappIsUnavailableForThisVenue
            : l.contactTheVenueToCompleteConfirmation,
      _ => l.payAtTheVenueAfterYourRequest,
    };
    final radius = BorderRadius.circular(18);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.soft : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? AppColors.brand : AppColors.line),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: unavailable ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      DetailText(title, bold: true, size: 15),
                      if (method == 'online')
                        const PaymentSchemeIcons()
                      else
                        DetailText(subtitle, size: 11, color: AppColors.muted),
                    ],
                  ),
                ),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    MembershipIcon(selected ? '2b136' : 'a628c', size: 24),
                    if (selected) const MembershipIcon('c7403', size: 12),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CheckoutFooter extends StatelessWidget {
  const CheckoutFooter({
    super.key,
    required this.price,
    required this.loading,
    required this.busy,
    required this.online,
    required this.onSubmit,
  });
  final String price;
  final bool loading, busy, online;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    child: SafeArea(
      top: false,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DetailText(
                  context.l10n.total,
                  size: 11,
                  color: AppColors.muted,
                ),
                DetailText(price, size: 23, bold: true, color: AppColors.brand),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: loading
                ? const CheckoutShimmer.button()
                : MembershipAction(
                    busy
                        ? context.l10n.sending
                        : online
                        ? context.l10n.payOnline
                        : context.l10n.sendRequest,
                    onTap: busy ? null : onSubmit,
                  ),
          ),
        ],
      ),
    ),
  );
}

class CheckoutNotes extends StatelessWidget {
  const CheckoutNotes({
    super.key,
    required this.controller,
    required this.enabled,
  });
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    maxLength: 2000,
    minLines: 1,
    maxLines: 3,
    decoration: InputDecoration(
      counterText: '',
      prefixIcon: const Icon(Icons.edit_note_rounded, color: AppColors.muted),
      labelText: context.l10n.notesOptional,
      hintText: context.l10n.addAnyDetailsYouDLikeTo,
    ),
  );
}

/// Shared status and reference hierarchy for packages and timed bookings.
class BookingStatusCard extends StatelessWidget {
  const BookingStatusCard({
    super.key,
    required this.type,
    required this.status,
    required this.reference,
    required this.detail,
    required this.ready,
    required this.pending,
  });
  final String type, status, reference, detail;
  final bool ready, pending;

  @override
  Widget build(BuildContext context) => MembershipBox(
    color: AppColors.brand,
    padding: 20,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(child: DetailText(type, size: 13, color: Colors.white)),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                ready
                    ? Icons.check_circle_outline_rounded
                    : pending
                    ? Icons.schedule_rounded
                    : Icons.info_outline_rounded,
                color: AppColors.lime,
                size: 24,
              ),
            ),
          ],
        ),
        DetailText(status, size: 25, bold: true, color: Colors.white),
        DetailText(
          detail,
          size: 13,
          color: Colors.white.withValues(alpha: .85),
        ),
        Divider(height: 1, color: Colors.white.withValues(alpha: .2)),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DetailText(
              context.l10n.bookingReference,
              size: 12,
              color: Colors.white,
            ),
            SelectableText(
              reference,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                color: AppColors.lime,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class BookingDetailSection extends StatelessWidget {
  const BookingDetailSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => MembershipBox(
    padding: 18,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Row(
          spacing: 10,
          children: [
            Icon(icon, size: 21, color: AppColors.brand),
            Expanded(child: DetailText(title, size: 16, bold: true)),
          ],
        ),
        ...children,
      ],
    ),
  );
}

class BookingDetailRow extends StatelessWidget {
  const BookingDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
  });
  final String label, value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(14) > 19;
      final labelWidget = DetailText(label, size: 13, color: AppColors.muted);
      final valueWidget = DetailText(
        value,
        size: emphasized ? 20 : 14,
        bold: true,
        color: emphasized ? AppColors.brand : AppColors.ink,
        align: stacked ? TextAlign.start : TextAlign.end,
      );
      return stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [labelWidget, valueWidget],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Expanded(child: labelWidget),
                Flexible(child: valueWidget),
              ],
            );
    },
  );
}
