import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final mapsConfiguredProvider = FutureProvider<bool>((ref) async {
  try {
    return await const MethodChannel(
          'sa.mudmar/maps_config',
        ).invokeMethod<bool>('isConfigured') ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
});
