import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/session_controller.dart';
import 'providers.dart';

final ownerMessenger = GlobalKey<ScaffoldMessengerState>();

final ownerNotificationsProvider = Provider<void>((ref) {
  final session = ref.watch(sessionProvider);
  final api = ref.watch(apiClientProvider);
  StreamSubscription<String>? refresh;
  StreamSubscription<RemoteMessage>? foreground;
  int generation = 0;
  int? registered;
  Future<void> save(String token, int current) async {
    if (generation != current || session.status != SessionStatus.signedIn) {
      return;
    }
    try {
      await api.request(
        'PUT',
        'owner/me/fcm-token',
        body: {'fcm_token': token},
      );
    } catch (_) {
      debugPrint('Owner notification registration unavailable');
    }
  }

  Future<void> register(int current) async {
    if (kIsWeb ||
        ![
          TargetPlatform.android,
          TargetPlatform.iOS,
        ].contains(defaultTargetPlatform)) {
      return;
    }
    const appId = String.fromEnvironment('OWNER_FIREBASE_APP_ID');
    const apiKey = String.fromEnvironment('OWNER_FIREBASE_API_KEY');
    const sender = String.fromEnvironment('OWNER_FIREBASE_SENDER_ID');
    if (appId.isEmpty || apiKey.isEmpty || sender.isEmpty) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          appId: appId,
          apiKey: apiKey,
          messagingSenderId: sender,
          projectId: 'mudmar-67a80',
          iosBundleId: 'com.mudmar.owner',
        ),
      );
      if (generation != current) return;
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      if (generation != current) return;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      } else {
        foreground = FirebaseMessaging.onMessage.listen((message) {
          final body = message.notification?.body;
          if (body != null && current == generation) {
            ownerMessenger.currentState?.showSnackBar(
              SnackBar(content: Text(body)),
            );
          }
        });
      }
      if (generation != current) return;
      // ignore: deprecated_member_use
      refresh = messaging.onTokenRefresh.listen(
        (token) => save(token, current),
        onError: (Object _) {},
      );
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        for (var i = 0; i < 20 && current == generation; i++) {
          if (await messaging.getAPNSToken() != null) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      if (generation != current) return;
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await save(token, current);
    } catch (_) {
      debugPrint('Owner Firebase initialization unavailable');
    }
  }

  void clear() {
    generation++;
    registered = null;
    refresh?.cancel();
    foreground?.cancel();
  }

  Future<void> syncLanguage() async {
    if (session.status != SessionStatus.signedIn) return;
    try {
      await api.request('GET', 'me');
    } catch (_) {
      debugPrint('Owner language sync unavailable');
    }
  }

  void changed() {
    if (session.status != SessionStatus.signedIn) {
      clear();
    } else if (registered != session.revision) {
      clear();
      registered = session.revision;
      unawaited(syncLanguage());
      unawaited(register(generation));
    }
  }

  ref.listen(localeProvider, (_, _) => unawaited(syncLanguage()));
  session.addListener(changed);
  changed();
  ref.onDispose(() {
    session.removeListener(changed);
    clear();
  });
});
