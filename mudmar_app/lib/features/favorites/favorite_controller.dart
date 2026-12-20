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

class _FavoriteEdit {
  _FavoriteEdit(this.token, this.value);

  final String token;
  bool value;
}

class FavoriteController extends AsyncNotifier<bool> {
  FavoriteController(this.placeId);
  final String placeId;
  _FavoriteEdit? _pending;

  bool _active(_FavoriteEdit edit) =>
      ref.mounted &&
      identical(_pending, edit) &&
      ref.read(authProvider).value?.token == edit.token;

  @override
  Future<bool> build() async {
    final session = await ref.watch(authProvider.future);
    if (session == null) return false;
    final saved =
        ref.watch(
          catalogFavoritesProvider.select((values) => values[placeId]),
        ) ??
        false;
    final pending = _pending;
    return pending != null && pending.token == session.token
        ? pending.value
        : saved;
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
    final session =
        ref.read(authProvider).value ?? await ref.read(authProvider.future);
    if (!ref.mounted) return;
    if (session == null) {
      throw AuthFailure(
        ref.read(appLocalizationsProvider).signInToSaveFavourites,
      );
    }
    final token = session.token;
    if (!state.hasValue) await future;
    if (!ref.mounted || ref.read(authProvider).value?.token != token) return;

    // Only the first tap runs the writer. Later taps replace its target.
    final pending = _pending;
    if (pending != null && pending.token == token) {
      pending.value = !pending.value;
      state = AsyncData(pending.value);
      return;
    }

    final cached = ref.read(catalogFavoritesProvider)[placeId];
    final displayed = state.value ?? cached ?? false;
    bool? confirmed;
    final edit = _FavoriteEdit(token, !displayed);
    _pending = edit;
    state = AsyncData(edit.value);
    var wrote = false;
    try {
      // A card loaded before login may have no authenticated catalog state.
      confirmed = cached ?? await _status(token);
      if (!_active(edit)) return;
      final client = ref.read(authClientProvider);
      final uri = Uri.parse('${ApiConfig.baseUrl}/favorites/$placeId');
      final headers = {
        'Accept': 'application/json',
        'Accept-Language': ref.read(localeProvider).languageCode,
        'Authorization': 'Bearer $token',
      };
      var uncertain = false;
      while (uncertain || edit.value != confirmed) {
        final target = edit.value;
        try {
          final response =
              await (target
                      ? client.put(uri, headers: headers)
                      : client.delete(uri, headers: headers))
                  .timeout(const Duration(seconds: 20));
          if (!_active(edit)) return;
          if (response.statusCode != (target ? 200 : 204)) {
            throw AuthFailure(
              ref
                  .read(appLocalizationsProvider)
                  .unableToSaveFavouritesPleaseTryAgain,
            );
          }
          uncertain = false;
          confirmed = target;
          wrote = true;
        } catch (_) {
          if (!_active(edit)) return;
          if (edit.value == target) rethrow;
          // The superseded write may have reached the server despite a
          // connection error. Explicitly send the latest selection.
          uncertain = true;
        }
      }
    } finally {
      if (_active(edit)) {
        _pending = null;
        if (confirmed != null) {
          ref.read(catalogFavoritesProvider.notifier).merge(token, {
            placeId: confirmed,
          });
        }
        state = AsyncData(
          confirmed ?? ref.read(catalogFavoritesProvider)[placeId] ?? displayed,
        );
        if (wrote) ref.read(favoriteRevisionProvider.notifier).changed();
      } else if (identical(_pending, edit)) {
        _pending = null;
      }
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
