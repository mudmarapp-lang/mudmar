import '../../../l10n/localization.dart';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/design/app_theme.dart';
import '../domain/venue.dart';

final mapCenterMarkerProvider = FutureProvider.autoDispose<BitmapDescriptor>((
  ref,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(3);
  const center = Offset(20, 20);
  canvas.drawCircle(
    center,
    20,
    Paint()..color = AppColors.brand.withValues(alpha: .16),
  );
  canvas.drawCircle(center, 12, Paint()..color = Colors.white);
  canvas.drawCircle(center, 9, Paint()..color = AppColors.brand);
  canvas.drawCircle(center, 3, Paint()..color = Colors.white);
  final picture = recorder.endRecording();
  final image = await picture.toImage(120, 120);
  picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return BitmapDescriptor.bytes(
    bytes!.buffer.asUint8List(),
    width: 40,
    height: 40,
  );
});

final mapMarkerProvider = FutureProvider.autoDispose
    .family<BitmapDescriptor, (Venue, bool)>((ref, input) async {
      final l10n = ref.watch(appLocalizationsProvider);
      final (venue, selected) = input;
      ui.Image? photo;
      if (venue.image.isNotEmpty) {
        final stream = NetworkImage(
          venue.image,
        ).resolve(ImageConfiguration.empty);
        final result = Completer<ui.Image>();
        late ImageStreamListener listener;
        listener = ImageStreamListener(
          (info, _) {
            if (!result.isCompleted) result.complete(info.image.clone());
          },
          onError: (Object error, StackTrace? stack) {
            if (!result.isCompleted) result.completeError(error, stack);
          },
        );
        stream.addListener(listener);
        try {
          photo = await result.future.timeout(const Duration(seconds: 8));
        } catch (_) {
          /* Keep the neutral marker when the photo cannot load. */
        } finally {
          stream.removeListener(listener);
        }
      }
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(2)
        ..translate(22, 16);
      final ring = await vg.loadPicture(
        SvgAssetLoader(
          selected
              ? 'assets/design/map_imgMarkerRing.svg'
              : 'assets/design/map_imgMarkerRing1.svg',
        ),
        null,
      );
      canvas.save();
      canvas.translate(-19, -15);
      canvas.drawPicture(ring.picture);
      canvas.restore();
      ring.picture.dispose();
      if (photo != null) {
        canvas.save();
        canvas.clipPath(Path()..addOval(const Rect.fromLTWH(8, 6, 62, 62)));
        paintImage(
          canvas: canvas,
          rect: const Rect.fromLTWH(8, 6, 62, 62),
          image: photo,
          fit: BoxFit.cover,
        );
        canvas.restore();
        photo.dispose();
      }
      final badge = RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 63, 54, 25),
        const Radius.circular(12),
      );
      canvas.drawRRect(
        badge,
        Paint()..color = selected ? AppColors.brand : Colors.white,
      );
      final label = TextPainter(
        textDirection: l10n.localeName == 'ar'
            ? TextDirection.rtl
            : TextDirection.ltr,
        text: TextSpan(
          text: venue.rating == null
              ? '—'
              : formatNumber(venue.rating!, l10n.localeName),
          style: TextStyle(
            fontFamily: 'ThmanyahSans',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.brand,
          ),
        ),
      )..layout(maxWidth: 54);
      label.paint(canvas, Offset(28 - label.width / 2, 66));
      final star = await vg.loadPicture(
        const SvgAssetLoader('assets/design/map_imgIconStar.svg'),
        null,
      );
      canvas.save();
      canvas.translate(45, 69);
      canvas.scale(12 / star.size.width, 12 / star.size.height);
      canvas.drawPicture(star.picture);
      canvas.restore();
      star.picture.dispose();
      final picture = recorder.endRecording();
      final image = await picture.toImage(244, 244);
      picture.dispose();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return BitmapDescriptor.bytes(
        bytes!.buffer.asUint8List(),
        width: 96,
        height: 96,
      );
    });
