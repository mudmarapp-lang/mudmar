import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A Riverpod StateProvider that mirrors the EasyLocalization locale.
/// Use `LanguageNotifier` to switch languages from anywhere in the app.
///
/// Usage:
///   // Read the current locale:
///   final locale = ref.watch(localeProvider);
///
///   // Change the locale (also persists via EasyLocalization):
///   ref.read(localeProvider.notifier).setLocale(context, const Locale('ar'));
final localeProvider = StateNotifierProvider<LanguageNotifier, Locale>((ref) {
  return LanguageNotifier();
});

class LanguageNotifier extends StateNotifier<Locale> {
  LanguageNotifier() : super(const Locale('ar'));

  /// Must be called once on app start after EasyLocalization initialises.
  void init(Locale locale) {
    state = locale;
  }

  /// Changes the locale both in Riverpod state and in EasyLocalization
  /// (which persists it to SharedPreferences automatically).
  Future<void> setLocale(BuildContext context, Locale locale) async {
    await context.setLocale(locale);
    state = locale;
  }

  bool get isArabic => state.languageCode == 'ar';
}
