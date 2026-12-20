import '../../l10n/localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/authenticated_api.dart';

import '../auth/auth_controller.dart';
import '../favorites/favorite_controller.dart';

export '../../core/network/authenticated_api.dart' show AuthenticatedApi;

// Preserve the existing profile API interface for other features.
typedef ProfileApi = AuthenticatedApi;

final profileApiProvider = authenticatedApiProvider;

final profileProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  ref.watch(favoriteRevisionProvider);
  ref.watch(localeProvider);
  final token = ref.watch(authProvider).value?.token;
  if (token == null) return Future.value({});
  return ref.watch(profileApiProvider).request('profile');
}, retry: (_, _) => null);
