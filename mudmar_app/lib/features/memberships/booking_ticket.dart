import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/design/app_theme.dart';
import '../../l10n/localization.dart';
import '../discovery/presentation/widgets/place_widgets.dart';
import 'booking_controller.dart';
import 'membership.dart';

class BookingStatusCard extends ConsumerWidget {
  const BookingStatusCard({
    super.key,
    required this.booking,
    required this.guidance,
  });
  final Membership booking;
  final String guidance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final l = context.l10n;
    final pass = b.canShowQr ? ref.watch(accessProvider(b.id)) : null;
    // Only the issued pass can be used as a short code at reception.
    final raw = pass?.asData?.value['code'];
    final code = raw is String && raw.trim().isNotEmpty ? raw : null;
    final loading = pass?.isLoading == true;
    final failed = pass != null && !loading && code == null;
    final (base, highlight, accent, icon) = switch (b.bookingState) {
      'cancelled' => (
        const Color(0xff622339),
        const Color(0xff933e50),
        const Color(0xffffd7d9),
        Icons.cancel_outlined,
      ),
      _ when b.bookingState == 'completed' || b.expired => (
        const Color(0xff344743),
        const Color(0xff526961),
        const Color(0xffe4efe9),
        Icons.history_rounded,
      ),
      'pending' => (
        const Color(0xff70400c),
        const Color(0xff945912),
        const Color(0xffffe19a),
        Icons.schedule_rounded,
      ),
      _ => (
        const Color(0xff093e35),
        AppColors.brand,
        AppColors.lime,
        Icons.check_circle_outline_rounded,
      ),
    };
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              Icon(icon, color: base, size: 16),
              Flexible(
                child: DetailText(
                  b.status(l),
                  size: 12,
                  bold: true,
                  color: base,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        DetailText(b.packageName(l), size: 19, bold: true, color: Colors.white),
        DetailText(b.name(l), size: 13, color: Colors.white),
        if (b.isSlot ||
            (b.end != null && !b.pending && b.bookingState == 'confirmed')) ...[
          const SizedBox(height: 4),
          DetailText(
            b.isSlot ? b.dates(l) : l.validUntil(membershipDate(b.end, l)),
            size: 12,
            color: accent,
          ),
        ],
      ],
    );
    final qr = code == null
        ? null
        : Semantics(
            button: true,
            label: l.enlargeEntryCode,
            excludeSemantics: true,
            onTap: () => _enlarge(context, code),
            child: Tooltip(
              message: l.enlargeEntryCode,
              child: GestureDetector(
                onTap: () => _enlarge(context, code),
                child: _qr(context, code, 106),
              ),
            ),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [highlight, base],
          ),
        ),
        child: CustomPaint(
          painter: _TrackPainter(Directionality.of(context)),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (qr == null) {
                      return SizedBox(width: double.infinity, child: info);
                    }
                    if (constraints.maxWidth < 260 ||
                        MediaQuery.textScalerOf(context).scale(14) > 18) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          info,
                          Center(child: qr),
                        ],
                      );
                    }
                    return Row(
                      spacing: 12,
                      children: [
                        Expanded(child: info),
                        qr,
                      ],
                    );
                  },
                ),
              ),
              if (loading)
                const LinearProgressIndicator(
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                  minHeight: 2,
                )
              else if (failed)
                TextButton.icon(
                  onPressed: () => ref.invalidate(accessProvider(b.id)),
                  style: TextButton.styleFrom(foregroundColor: accent),
                  icon: const Icon(Icons.refresh),
                  label: Text('${l.unableToDisplayEntryCode} · ${l.tryAgain}'),
                ),
              if (!b.canShowQr ||
                  code != null ||
                  b.accessState != 'available' && b.hasLifecycle)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                  child: DetailText(
                    guidance,
                    size: 12,
                    color: Colors.white,
                    align: TextAlign.center,
                  ),
                ),
              const SizedBox(
                height: 16,
                width: double.infinity,
                child: CustomPaint(painter: _Perforation()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 12, 8),
                child: loading
                    ? const SizedBox(height: 48)
                    : _CodeRow(
                        label: code == null ? l.bookingReference : l.entryCode,
                        value: code ?? b.reference,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _qr(BuildContext context, String code, double size) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: QrImageView(
      data: code,
      size: size,
      padding: EdgeInsets.all(size * .14),
      backgroundColor: Colors.white,
      semanticsLabel: context.l10n.entryCode,
    ),
  );

  void _enlarge(BuildContext context, String code) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DetailText(booking.name(context.l10n), bold: true),
                  ),
                  const CloseButton(),
                ],
              ),
              LayoutBuilder(
                builder: (context, box) =>
                    _qr(context, code, box.maxWidth.clamp(0.0, 340.0)),
              ),
              SelectableText(
                code,
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DetailText(
                context.l10n.bookingReference,
                color: AppColors.muted,
                size: 12,
              ),
              SelectableText(
                booking.reference,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CodeRow extends StatelessWidget {
  const _CodeRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        DetailText(label, color: Colors.white, size: 13),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: value));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.ticketCopied)),
              );
            }
          },
          icon: Icon(
            Icons.copy_rounded,
            size: 17,
            semanticLabel: MaterialLocalizations.of(context).copyButtonLabel,
          ),
          label: Text(
            value,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: .5,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter(this.direction);
  final TextDirection direction;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (direction == TextDirection.ltr) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final paint = Paint()
      ..color = const Color(0x16ffffff)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.translate(6, 65);
    canvas.rotate(-.56);
    for (int i = 0; i < 6; i++) {
      final r = 80.0 + 9 * i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(-r, -r, r, 460),
          Radius.circular(r),
        ),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrackPainter oldDelegate) =>
      direction != oldDelegate.direction;
}

class _Perforation extends CustomPainter {
  const _Perforation();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.paper;
    canvas.drawCircle(const Offset(0, 8), 8, paint);
    canvas.drawCircle(Offset(size.width, 8), 8, paint);
    paint.color = Colors.white38;
    for (double x = 16; x < size.width - 16; x += 9) {
      canvas.drawLine(Offset(x, 8), Offset(x + 5, 8), paint);
    }
  }

  @override
  bool shouldRepaint(_Perforation oldDelegate) => false;
}
