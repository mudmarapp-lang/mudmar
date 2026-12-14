import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'core/storage/hive_manager.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Localization
  await EasyLocalization.ensureInitialized();
  
  // Initialize Hive for offline storage
  await HiveManager.init();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('ar'),
      child: ProviderScope(
        child: DevicePreview(
          enabled: !kReleaseMode,
          builder: (context) => const GrowthWorldApp(),
        ),
      ),
    ),
  );
}
