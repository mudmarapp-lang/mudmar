import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> load(String path) async =>
    (await (await ui.instantiateImageCodec(
      await File(path).readAsBytes(),
    )).getNextFrame()).image;
const dark = Color(0xff083f35),
    green = Color(0xff146551),
    lime = Color(0xffd7f779),
    paper = Color(0xfffafbf3);
void photo(Canvas c, ui.Image i, Rect r) {
  paintImage(
    canvas: c,
    rect: r,
    image: i,
    fit: BoxFit.cover,
    filterQuality: FilterQuality.high,
  );
}

void label(
  Canvas c,
  String s,
  double x,
  double y,
  double size,
  double max,
  Color ink,
  bool ar,
) {
  final p = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: 'ThmanyahSans',
        fontWeight: FontWeight.bold,
        fontSize: size,
        color: ink,
        height: 1.24,
      ),
    ),
    textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
  )..layout();
  final scale = p.width > max ? max / p.width : 1.0;
  c.save();
  c.translate(x, y);
  c.scale(scale);
  p.paint(c, Offset(-p.width / 2, -p.height / 2));
  c.restore();
}

void tracks(Canvas c, Color col, double x, double y) {
  c.save();
  c.translate(x, y);
  c.rotate(-.48);
  for (int j = 0; j < 7; j++) {
    final d = 44.0 * j;
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-790 - d, -270 - d, 790 + d, 270 + d),
        Radius.circular(270 + d),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = col
        ..strokeWidth = 5,
    );
  }
  c.restore();
}

Future<void> art(String path, int w, int h, void Function(Canvas) draw) async {
  for (final k in [1.0, .24]) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)..scale(k);
    draw(c);
    final img = await rec.endRecording().toImage(
      (w * k).round(),
      (h * k).round(),
    );
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    await File(
      k == 1
          ? '../play-store/$path.png'
          : '/tmp/play-${path.replaceAll('/', '-')}.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    img.dispose();
  }
}

void main() {
  testWidgets('Play Store artwork', (tester) async {
    await tester.runAsync(() async {
      await (FontLoader(
        'ThmanyahSans',
      )..addFont(rootBundle.load('assets/fonts/thmanyahsans-Bold.otf'))).load();
      final icon = await load(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
      );
      await art(
        'icon',
        512,
        512,
        (c) => photo(c, icon, const Rect.fromLTWH(0, 0, 512, 512)),
      );
      final sports = [
        for (final id in ['gym', 'football', 'padel', 'swimming', 'tennis'])
          await load('../laravel-backend/public/images/landing-$id.jpg'),
      ];
      for (final lang in ['ar', 'en']) {
        final ar = lang == 'ar';
        await art('$lang/mudmar-$lang-sports', 1024, 500, (c) {
          c.drawColor(dark, BlendMode.src);
          tracks(c, const Color(0x2015c598), 470, 110);
          photo(c, sports.first, const Rect.fromLTWH(0, 0, 410, 500));
          for (var j = 0; j < 4; j++) {
            final y = -8.0 + 130 * j;
            final x = j == 0 || j == 3 ? 352.0 : 389.0;
            final box = RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, 146, 126),
              const Radius.circular(26),
            );
            c.drawRRect(box.inflate(5), Paint()..color = dark);
            c.save();
            c.clipRRect(box);
            paintImage(
              canvas: c,
              image: sports[j + 1],
              rect: box.outerRect,
              fit: BoxFit.cover,
              alignment: j == 2 ? Alignment.center : Alignment.topCenter,
              filterQuality: FilterQuality.high,
            );
            c.restore();
          }
          label(c, ar ? 'مضمار' : 'Mudmar', 774, 117, 94, 400, paper, ar);
          label(c, ar ? 'أندية رياضية' : 'Gyms', 774, 219, 64, 407, lime, ar);
          final rows = ar
              ? [
                  'كرة قدم   •   بادل   •   تنس',
                  'مسابح   •   صالات رياضية',
                  'رياضات قتالية   •   رياضات أخرى',
                ]
              : [
                  'Football   •   Padel   •   Tennis',
                  'Swimming   •   Sports halls',
                  'Martial arts   •   Other sports',
                ];
          for (var j = 0; j < 3; j++) {
            label(
              c,
              rows[j],
              774,
              299 + 48.0 * j,
              ar ? 33 : 31,
              416,
              paper,
              ar,
            );
          }
        });
        final items = [
          (
            'home',
            'اكتشف وين تلعب',
            'Find your next venue',
            'أندية وملاعب في مكان واحد',
            'Gyms and courts in one place',
          ),
          (
            'nearby',
            'الأقرب لك أولاً',
            'See what’s nearby',
            'شوف المسافة والأماكن المفتوحة الآن',
            'Check distances and what’s open now',
          ),
          (
            'search',
            'قارن قبل ما تختار',
            'Compare your options',
            'الأسعار والتقييمات بنظرة واحدة',
            'Prices and ratings at a glance',
          ),
          (
            'ai',
            'اسأل مضمار',
            'Ask Mudmar',
            'قل لنا وش ودّك تلعب وكم ميزانيتك',
            'Tell us your sport and budget',
          ),
        ];
        for (var j = 0; j < items.length; j++) {
          final item = items[j],
              screen = await load('/tmp/mudmar-$lang-${item.$1}-2.2.png');
          final light = j == 1 || j == 2;
          await art('$lang/mudmar-$lang-0${j + 1}-${item.$1}', 1080, 1920, (c) {
            c.drawColor([dark, lime, paper, green][j], BlendMode.src);
            tracks(
              c,
              light ? const Color(0x23146551) : const Color(0x44d7f779),
              j.isEven ? 300 : 820,
              1040,
            );
            label(
              c,
              ar ? item.$2 : item.$3,
              540,
              148,
              99,
              952,
              light ? dark : paper,
              ar,
            );
            label(
              c,
              ar ? item.$4 : item.$5,
              540,
              272,
              51,
              935,
              light ? green : lime,
              ar,
            );
            final frame = RRect.fromRectAndRadius(
              const Rect.fromLTWH(119, 380, 842, 1800),
              const Radius.circular(88),
            );
            c.drawShadow(Path()..addRRect(frame), Colors.black, 32, true);
            c.drawRRect(frame, Paint()..color = const Color(0xff102523));
            final inner = RRect.fromRectAndRadius(
              const Rect.fromLTWH(136, 397, 808, 1749),
              const Radius.circular(72),
            );
            c.clipRRect(inner);
            photo(c, screen, inner.outerRect);
          });
          screen.dispose();
        }
      }
    });
  });
}
