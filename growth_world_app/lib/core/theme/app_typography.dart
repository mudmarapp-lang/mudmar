import 'package:flutter/material.dart';

class AppTypography {
  static const String arabicFontFamily = "ThmanyahSerifText";

  // static const String englishFontFamily = 'Inter';

  static TextStyle get textXs => const TextStyle(fontSize: 12, height: 1.5);
  static TextStyle get textSm => const TextStyle(fontSize: 14, height: 1.5);
  static TextStyle get textBase => const TextStyle(fontSize: 16, height: 1.5);
  static TextStyle get textLg => const TextStyle(fontSize: 18, height: 1.5);
  static TextStyle get textXl => const TextStyle(fontSize: 20, height: 1.5);
  static TextStyle get text2xl => const TextStyle(fontSize: 24, height: 1.5);
  static TextStyle get text3xl => const TextStyle(fontSize: 30, height: 1.5);
  static TextStyle get text4xl => const TextStyle(fontSize: 36, height: 1.5);

  static const FontWeight fontLight = FontWeight.w300;
  static const FontWeight fontNormal = FontWeight.w400;
  static const FontWeight fontMedium = FontWeight.w500;
  static const FontWeight fontSemiBold = FontWeight.w600;
  static const FontWeight fontBold = FontWeight.w700;
  static const FontWeight fontBlack = FontWeight.w900;
}
