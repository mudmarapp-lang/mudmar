import '../../l10n/localization.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_config.dart';
import '../auth/auth_controller.dart';
import '../favorites/favorite_controller.dart';

final profileApiProvider = Provider((ref) => ProfileApi(ref));

class ProfileApi {
  ProfileApi(this.ref);
  final Ref ref;

  Future<Map<String, dynamic>> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    final session = await ref.read(authProvider.future);
    if (session == null) {
      throw AuthFailure(ref.read(appLocalizationsProvider).signInToContinue);
    }
    final client = ref.read(authClientProvider);
    final uri = Uri.parse('${ApiConfig.baseUrl}/$path');
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Accept-Language': ref.read(localeProvider).languageCode,
      'Authorization': 'Bearer ${session.token}',
    };
    try {
      final response = await (switch (method) {
        'POST' => client.post(uri, headers: headers, body: jsonEncode(body)),
        'PATCH' => client.patch(uri, headers: headers, body: jsonEncode(body)),
        'PUT' => client.put(uri, headers: headers, body: jsonEncode(body)),
        _ => client.get(uri, headers: headers),
      }).timeout(Duration(seconds: path == 'ai/assistant' ? 45 : 20));
      if (!ref.mounted ||
          ref.read(authProvider).value?.token != session.token) {
        throw AuthFailure(
          ref
              .read(appLocalizationsProvider)
              .yourAccountSessionHasChangedPleaseTry,
        );
      }
      if (response.statusCode == 401) {
        await ref.read(authProvider.notifier).clearSession();
        throw AuthFailure(
          ref.read(appLocalizationsProvider).yourSessionHasExpiredPleaseSignIn,
        );
      }
      final data = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode >= 400) {
        final errors = data['errors'] as Map<String, dynamic>?;
        throw AuthFailure(
          errors?.values.firstOrNull?.first as String? ??
              data['message'] as String? ??
              ref.read(appLocalizationsProvider).unableToSaveChanges,
        );
      }
      return data;
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw AuthFailure(
        ref.read(appLocalizationsProvider).unableToConnectPleaseTryAgain,
      );
    }
  }
}

final profileProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  ref.watch(favoriteRevisionProvider);
  ref.watch(localeProvider);
  final token = ref.watch(authProvider).value?.token;
  if (token == null) return Future.value({});
  return ref.watch(profileApiProvider).request('profile');
}, retry: (_, _) => null);
