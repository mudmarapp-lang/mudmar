import 'package:flutter/material.dart';

/// Semantic tokens from the customer Figma file.
abstract final class AppColors {
  static const paper = Color(0xFFF7F8F2);
  static const ink = Color(0xFF163C35);
  static const brand = Color(0xFF165D4B);
  static const soft = Color(0xFFEAF1E7);
  static const lime = Color(0xFFD6F279);
  static const muted = Color(0xFF65766F);
  static const line = Color(0xFFE3E9DF);
}

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    fontFamily: 'ThmanyahSans',
    scaffoldBackgroundColor: AppColors.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      primary: AppColors.brand,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
    ),
    textTheme:
        const TextTheme(
              headlineMedium: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
              titleLarge: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
              titleMedium: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
              bodyLarge: TextStyle(fontSize: 16, height: 1.5),
              bodyMedium: TextStyle(fontSize: 15, height: 1.5),
              bodySmall: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.muted,
              ),
            )
            .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink)
            .copyWith(
              bodySmall: const TextStyle(
                fontFamily: 'ThmanyahSans',
                fontSize: 12,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(
          fontFamily: 'ThmanyahSans',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.line),
      ),
    ),
  );
}
