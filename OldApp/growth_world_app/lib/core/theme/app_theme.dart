import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.brand,
      scaffoldBackgroundColor: AppColors.pageBg,
      fontFamily: AppTypography.arabicFontFamily,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.headerBg,
        foregroundColor: AppColors.headerText,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.brand,
        secondary: AppColors.brandDark,
        surface: AppColors.cardBg,
        error: AppColors.danger,
      ),
      textTheme: TextTheme(
        displayLarge: AppTypography.text4xl.copyWith(color: AppColors.textHeading, fontWeight: AppTypography.fontBold),
        displayMedium: AppTypography.text3xl.copyWith(color: AppColors.textHeading, fontWeight: AppTypography.fontBold),
        displaySmall: AppTypography.text2xl.copyWith(color: AppColors.textHeading, fontWeight: AppTypography.fontBold),
        headlineLarge: AppTypography.textXl.copyWith(color: AppColors.textHeading, fontWeight: AppTypography.fontSemiBold),
        headlineMedium: AppTypography.textLg.copyWith(color: AppColors.textHeading, fontWeight: AppTypography.fontSemiBold),
        titleLarge: AppTypography.textBase.copyWith(color: AppColors.textHeading, fontWeight: AppTypography.fontSemiBold),
        bodyLarge: AppTypography.textBase.copyWith(color: AppColors.textBody, fontWeight: AppTypography.fontNormal),
        bodyMedium: AppTypography.textSm.copyWith(color: AppColors.textBody, fontWeight: AppTypography.fontNormal),
        bodySmall: AppTypography.textXs.copyWith(color: AppColors.textMuted, fontWeight: AppTypography.fontNormal),
        labelLarge: AppTypography.textBase.copyWith(color: AppColors.textHeading, fontWeight: AppTypography.fontMedium),
      ),
    );
  }
}
