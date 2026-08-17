import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:device_preview/device_preview.dart';
import 'core/di/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

import 'core/widgets/app_snackbar.dart';
import 'core/utils/snackbar_utils.dart';
import 'core/widgets/web_layout_wrapper.dart';

class GrowthWorldApp extends ConsumerWidget {
  const GrowthWorldApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // Read locale reactively from EasyLocalization so MaterialApp rebuilds
    // immediately on language change without requiring a restart.
    final locale = context.locale;
    final localizationDelegates = context.localizationDelegates;
    final supportedLocales = context.supportedLocales;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(localeProvider.notifier).init(locale);
    });

    return MaterialApp.router(
      title: 'Mudmar',
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      localizationsDelegates: localizationDelegates,
      supportedLocales: supportedLocales,
      locale: locale,
      builder: (context, child) {
        final overlay = Overlay(
          key: appGlobalOverlayKey,
          initialEntries: [
            if (child != null) OverlayEntry(builder: (context) => child),
          ],
        );
        return WebLayoutWrapper(
          child: DevicePreview.appBuilder(context, overlay),
        );
      },
      theme: AppTheme.darkTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
