import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/security/token_store.dart';
import '../features/auth/session_controller.dart';
import '../features/access/owner_context.dart';
import '../features/owner/data/owner_repository.dart';

final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('Preferences not initialized.'),
);
final apiConfigProvider = Provider<ApiConfig>(
  (ref) => ApiConfig.fromEnvironment(),
);
final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final saved = ref.read(preferencesProvider).getString('owner_locale');
    return Locale(saved == 'en' ? 'en' : 'ar');
  }

  Future<void> setLocale(Locale locale) async {
    if (!['ar', 'en'].contains(locale.languageCode)) return;
    await ref
        .read(preferencesProvider)
        .setString('owner_locale', locale.languageCode);
    state = locale;
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) {
  final config = ref.watch(apiConfigProvider);
  // Separate credentials even when two test servers share an environment name.
  final namespace = Uri.encodeComponent(
    '${config.environment.name}_${config.baseUri}',
  );
  return SecureTokenStore(const FlutterSecureStorage(), namespace: namespace);
});
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    config: ref.watch(apiConfigProvider),
    client: ref.watch(httpClientProvider),
    tokens: ref.watch(tokenStoreProvider),
    languageCode: () => ref.read(localeProvider).languageCode,
  ),
);
final sessionProvider = Provider<SessionController>((ref) {
  final session = SessionController(
    ref.watch(apiClientProvider),
    ref.watch(tokenStoreProvider),
  );
  ref.onDispose(session.dispose);
  unawaited(session.restore());
  return session;
});
final ownerRepositoryProvider = Provider<OwnerRepository>(
  (ref) => OwnerRepository(ref.watch(apiClientProvider)),
);

final ownerContextProvider = Provider<OwnerContext>((ref) {
  final context = OwnerContext(
    ref.watch(ownerRepositoryProvider),
    ref.watch(sessionProvider),
    ref.watch(preferencesProvider),
  );
  ref.onDispose(context.dispose);
  return context;
});
