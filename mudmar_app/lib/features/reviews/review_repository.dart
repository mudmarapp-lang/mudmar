import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_config.dart';
import '../auth/auth_controller.dart';
import '../discovery/domain/place_details.dart';

final reviewRepositoryProvider = Provider((ref) => ReviewRepository(ref));

class ReviewRepository {
  ReviewRepository(this.ref);
  final Ref ref;

  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async {
    final session = authenticated ? await ref.read(authProvider.future) : null;
    if (authenticated && session == null) {
      throw const AuthFailure('سجل الدخول للمتابعة.');
    }
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (session != null) 'Authorization': 'Bearer ${session.token}',
    };
    final client = ref.read(authClientProvider);
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/$path');
      final response =
          await (body == null
                  ? client.get(uri, headers: headers)
                  : client.post(uri, headers: headers, body: jsonEncode(body)))
              .timeout(const Duration(seconds: 20));
      if (response.statusCode >= 400) {
        if (response.statusCode == 409) {
          throw const AuthFailure('سبق أن أضفت تقييمًا لهذا الحجز.');
        }
        if (response.statusCode == 401) {
          throw const AuthFailure('انتهت الجلسة. سجل الدخول مجددًا.');
        }
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        throw AuthFailure(
          data['message'] as String? ?? 'تعذر إكمال الطلب. حاول مجددًا.',
        );
      }
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure('تعذر الاتصال. حاول مرة أخرى.');
    }
  }

  Future<Map<String, dynamic>> reviews(String id, int page) =>
      request('places/$id/reviews?page=$page&per_page=10');
  Future<DetailPage<Map<String, dynamic>>> bookings(String id, int page) async {
    final data = await request(
      'places/$id/review-bookings?page=$page&per_page=10',
      authenticated: true,
    );
    return DetailPage(
      (data['data'] as List).cast<Map<String, dynamic>>(),
      data['total'] as int,
      data['next_page_url'] == null ? null : (data['current_page'] as int) + 1,
    );
  }

  Future<void> submit(String bookingId, Map<String, dynamic> body) async {
    await request(
      'bookings/$bookingId/review',
      body: body,
      authenticated: true,
    );
  }

  Future<void> report(String id, String reason, String details) async {
    await request(
      'reviews/$id/reports',
      body: {'reason': reason, 'details': details},
      authenticated: true,
    );
  }
}
