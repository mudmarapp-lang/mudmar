import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';

class MapsLauncher {
  static Future<void> launchCoordinates(double? lat, double? lng, {String? googleMapsUrl}) async {
    if (googleMapsUrl != null && googleMapsUrl.isNotEmpty) {
      final Uri uri = Uri.parse(googleMapsUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    if (lat == null || lng == null) {
      return;
    }

    String url = '';
    if (kIsWeb) {
      url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    } else if (Platform.isAndroid) {
      // Android maps intent or web fallback
      url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    } else if (Platform.isIOS || Platform.isMacOS) {
      // iOS Apple maps or Google maps via web fallback which opens Google Maps app if installed
      url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    } else {
      url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    }

    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('Could not launch maps with url: $url');
    }
  }
}
