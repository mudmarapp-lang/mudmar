import 'package:flutter/material.dart';
import 'app_localizations.dart';
export 'app_localizations.dart';

extension OwnerLocalization on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
