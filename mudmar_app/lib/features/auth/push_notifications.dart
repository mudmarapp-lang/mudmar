import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_api_availability/google_api_availability.dart';

import '../../core/network/api_config.dart';
import '../../l10n/localization.dart';
import 'auth_controller.dart';

// Subscribe after session restoration so a cold-start tap can load protected details.
final bookingTapsProvider = StreamProvider.autoDispose<String>((ref) {
  if (kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android ||
      ref.watch(authProvider.select((value) => value.value?.token)) == null) {
    return const Stream.empty();
  }
  return const EventChannel('com.mudmar.app/booking_taps')
      .receiveBroadcastStream()
      .where(
        (id) =>
            id is String &&
            RegExp(r'^[1-9][0-9]*$').hasMatch(id) &&
            int.tryParse(id) != null,
      )
      .cast<String>();
}, retry: (_, _) => null);

// Save language even if push permission is denied or the device lacks FCM.
final notificationLanguageProvider = FutureProvider<void>((ref) async {
  final bearer = ref.watch(authProvider.select((value) => value.value?.token));
  final language = ref.watch(localeProvider).languageCode;
  if (bearer == null) return;
  try {
    await ref
        .read(authClientProvider)
        .get(
          Uri.parse('${ApiConfig.baseUrl}/me'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $bearer',
            'Accept-Language': language,
          },
        )
        .timeout(const Duration(seconds: 15));
  } catch (_) {
    debugPrint('Notification language sync unavailable');
  }
});

final pushNotificationsProvider = FutureProvider<void>((ref) async {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  if (kIsWeb || (!ios && defaultTargetPlatform != TargetPlatform.android)) {
    return;
  }
  final bearer = ref.watch(authProvider.select((value) => value.value?.token));
  if (bearer == null) return;

  try {
    if (!ios) {
      final availability = await GoogleApiAvailability.instance
          .checkGooglePlayServicesAvailability(false);
      if (!ref.mounted ||
          availability != GooglePlayServicesAvailability.success) {
        return;
      }
    }
    await Firebase.initializeApp();
    if (!ref.mounted) return;
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    if (!ref.mounted) return;

    if (ios) {
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (!ref.mounted) return;
    }

    if (!ios) {
      final foreground = FirebaseMessaging.onMessage.listen((message) async {
        final notification = message.notification;
        if (notification == null || !ref.mounted) return;
        try {
          await const MethodChannel(
            'com.mudmar.app/notifications',
          ).invokeMethod<void>('show', {
            'title': notification.title,
            'body': notification.body,
            'booking_id': message.data['booking_id'],
          });
        } on PlatformException {
          debugPrint('Notification display unavailable');
        }
      });
      ref.onDispose(foreground.cancel);
    }

    // Serialize updates so a slow initial request cannot overwrite a refresh.
    String? saved;
    var pending = Future<void>.value();
    void sync(String token) {
      pending = pending.then((_) async {
        if (!ref.mounted || saved == token) return;
        try {
          final response = await ref
              .read(authClientProvider)
              .put(
                Uri.parse('${ApiConfig.baseUrl}/me/fcm-token'),
                headers: {
                  'Accept': 'application/json',
                  'Authorization': 'Bearer $bearer',
                },
                body: {'fcm_token': token},
              )
              .timeout(const Duration(seconds: 20));
          if (response.statusCode == 204) {
            saved = token;
          } else {
            debugPrint('FCM registration failed (${response.statusCode})');
          }
        } catch (_) {
          debugPrint('FCM registration unavailable');
        }
      });
    }

    var refreshed = false;
    // The replacement API returns installation IDs, not FCM tokens.
    // ignore: deprecated_member_use
    final subscription = messaging.onTokenRefresh.listen((token) {
      refreshed = true;
      sync(token);
    }, onError: (Object _) => debugPrint('FCM refresh failed'));
    ref.onDispose(subscription.cancel);
    // APNs registration can finish after the permission dialog closes.
    // Keep the refresh listener active even if APNs is temporarily unavailable.
    if (ios) {
      for (var attempt = 0; attempt < 20; attempt++) {
        final apns = await messaging.getAPNSToken();
        if (!ref.mounted || refreshed) return;
        if (apns != null) break;
        if (attempt == 19) return;
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!ref.mounted || refreshed) return;
      }
    }
    // ignore: deprecated_member_use
    final token = await messaging.getToken();
    if (!refreshed && token != null) sync(token);
  } catch (_) {
    debugPrint('FCM initialization unavailable');
  }
});
