import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/location/location_cache.dart';
import 'features/discovery/presentation/discovery_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  LocationCache cache;
  try {
    cache = await LocationCache.open();
  } catch (_) {
    cache = LocationCache();
  }
  runApp(
    ProviderScope(
      overrides: [locationCacheProvider.overrideWithValue(cache)],
      child: const MudmarApp(),
    ),
  );
}
