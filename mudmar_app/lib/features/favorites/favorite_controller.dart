import '../../l10n/localization.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_config.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_sheet.dart';

final favoriteProvider =
    AsyncNotifierProvider.family<FavoriteController, bool, String>(
      FavoriteController.new,
      retry: (count, error) => null,
    );

// Values are scoped to the credential that fetched the catalog response.
final catalogFavoritesProvider =
    NotifierProvider<CatalogFavorites, Map<String, bool>>(CatalogFavorites.new);

class CatalogFavorites extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() {
    ref.watch(authProvider);
    return {};
  }

  void merge(String? token, Map<String, bool> values) {
    if (token != ref.read(authProvider).value?.token) return;
    state = {...state, ...values};
  }
}

// Only confirmed mutations advance this revision; catalog reads must not cause
// profile/list refetch loops when they merge the same heart states.
final favoriteRevisionProvider = NotifierProvider<FavoriteRevision, int>(
  FavoriteRevision.new,
);

class FavoriteRevision extends Notifier<int> {
  @override
  int build() {
    ref.watch(authProvider.select((auth) => auth.value?.token));
    return 0;
  }

  void changed() => state++;
}

class FavoriteController extends AsyncNotifier<bool> {
  FavoriteController(this.placeId);
  final String placeId;
  bool _saving = false;

  @override
  Future<bool> build() async {
    final session = await ref.watch(authProvider.future);
    if (session == null) return false;
    return ref.watch(
          catalogFavoritesProvider.select((values) => values[placeId]),
        ) ??
        false;
  }

  Future<bool> _status(String token) async {
    final response = await ref
        .read(authClientProvider)
        .get(
          Uri.parse('${ApiConfig.baseUrl}/places/$placeId'),
          headers: {
            'Accept': 'application/json',
            'Accept-Language': ref.read(localeProvider).languageCode,
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw AuthFailure(
        ref.read(appLocalizationsProvider).unableToLoadFavouritesPleaseTryAgain,
      );
    }
    return (jsonDecode(utf8.decode(response.bodyBytes))
            as Map<String, dynamic>)['favorited'] ==
        true;
  }

  Future<void> toggle() async {
    if (_saving) return;
    _saving = true;
    try {
      final session = await ref.read(authProvider.future);
      if (session == null) {
        throw AuthFailure(
          ref.read(appLocalizationsProvider).signInToSaveFavourites,
        );
      }
      final token = session.token;
      await future;
      // A guest may sign in after this card was loaded. Only that first tap
      // needs a status lookup if the authenticated catalog has not loaded yet.
      final current =
          ref.read(catalogFavoritesProvider)[placeId] ?? await _status(token);
      final client = ref.read(authClientProvider);
      final uri = Uri.parse('${ApiConfig.baseUrl}/favorites/$placeId');
      final headers = {
        'Accept': 'application/json',
        'Accept-Language': ref.read(localeProvider).languageCode,
        'Authorization': 'Bearer $token',
      };
      final response =
          await (current
                  ? client.delete(uri, headers: headers)
                  : client.put(uri, headers: headers))
              .timeout(const Duration(seconds: 20));
      if (response.statusCode != (current ? 204 : 200)) {
        throw AuthFailure(
          ref
              .read(appLocalizationsProvider)
              .unableToSaveFavouritesPleaseTryAgain,
        );
      }
      if (ref.mounted && ref.read(authProvider).value?.token == token) {
        ref.read(catalogFavoritesProvider.notifier).merge(token, {
          placeId: !current,
        });
        state = AsyncData(!current);
        ref.read(favoriteRevisionProvider.notifier).changed();
      }
    } finally {
      _saving = false;
    }
  }
}

void togglePlaceFavorite(BuildContext context, WidgetRef ref, String id) {
  requireAuth(context, () async {
    try {
      final provider = favoriteProvider(id);
      if (ref.read(provider).hasError) {
        ref.invalidate(provider);
      }
      await ref.read(provider.notifier).toggle();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ref
                  .read(appLocalizationsProvider)
                  .unableToSaveFavouritesPleaseTryAgain,
            ),
          ),
        );
      }
    }
  });
}
