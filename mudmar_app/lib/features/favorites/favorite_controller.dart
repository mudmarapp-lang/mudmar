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

class FavoriteController extends AsyncNotifier<bool> {
  FavoriteController(this.placeId);
  final String placeId;
  bool _saving = false;

  @override
  Future<bool> build() async {
    final session = await ref.watch(authProvider.future);
    if (session == null) return false;
    return _status(session.token);
  }

  Future<bool> _status(String token) async {
    final response = await ref
        .read(authClientProvider)
        .get(
          Uri.parse('${ApiConfig.baseUrl}/favorites/$placeId'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw const AuthFailure('تعذر تحميل المفضلة. حاول مرة أخرى.');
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
      if (session == null) throw const AuthFailure('سجل الدخول لحفظ المفضلة.');
      final token = session.token;
      // Await restored server state before deciding whether to save or remove.
      final current = await future;
      final client = ref.read(authClientProvider);
      final uri = Uri.parse('${ApiConfig.baseUrl}/favorites/$placeId');
      final headers = {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };
      final response =
          await (current
                  ? client.delete(uri, headers: headers)
                  : client.put(uri, headers: headers))
              .timeout(const Duration(seconds: 20));
      if (response.statusCode != (current ? 204 : 200)) {
        throw const AuthFailure('تعذر حفظ المفضلة. حاول مرة أخرى.');
      }
      if (ref.mounted && ref.read(authProvider).value?.token == token) {
        state = AsyncData(!current);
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
          const SnackBar(content: Text('تعذر حفظ المفضلة. حاول مرة أخرى.')),
        );
      }
    }
  });
}
