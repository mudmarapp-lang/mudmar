import 'package:intl/intl.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

const languagePreferenceKey = 'app_language';

/// Loaded before runApp to avoid flashing the wrong language at startup.
final initialLocaleProvider = Provider<Locale>((ref) => const Locale('ar'));
final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
final appLocalizationsProvider = Provider<AppLocalizations>(
  (ref) => lookupAppLocalizations(ref.watch(localeProvider)),
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => ref.read(initialLocaleProvider);

  Future<void> setLanguage(String languageCode) async {
    if (!['ar', 'en'].contains(languageCode)) {
      throw ArgumentError.value(languageCode, 'languageCode');
    }
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(languagePreferenceKey, languageCode)) {
      throw StateError('Unable to save language preference');
    }
    if (ref.mounted) state = Locale(languageCode);
  }
}

Future<Locale> loadSavedLocale() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    return Locale(
      preferences.getString(languagePreferenceKey) == 'en' ? 'en' : 'ar',
    );
  } catch (_) {
    return const Locale('ar');
  }
}

String formatDate(DateTime date, String locale, String pattern) {
  final value = DateFormat(pattern, locale).format(date);
  return locale.startsWith('ar')
      ? value.replaceAllMapped(
          RegExp(r'[0-9]'),
          (match) => '٠١٢٣٤٥٦٧٨٩'[int.parse(match[0]!)],
        )
      : value;
}

extension SearchResultLocalization on AppLocalizations {
  String searchResultCount(int count) {
    final digits = count.toString();
    final formattedCount = localeName.startsWith('ar')
        ? digits.replaceAllMapped(
            RegExp(r'[0-9]'),
            (match) => '٠١٢٣٤٥٦٧٨٩'[int.parse(match[0]!)],
          )
        : digits;
    return placesForYou(formattedCount, switch (count) {
      1 => 'one',
      2 => 'two',
      >= 3 && <= 10 => 'few',
      _ => 'other',
    });
  }
}
