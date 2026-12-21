import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_config.dart';
import 'booking_api.dart';
import 'membership.dart';

class BookingPage {
  const BookingPage(this.items, this.nextPage, this.total);
  final int? total;
  final List<Membership> items;
  final int? nextPage;
}

class BookingRepository {
  BookingRepository(this.api, {this.onCreated});
  final BookingApi api;

  /// Successful mutations notify the app even if the submitting UI has closed.
  final void Function()? onCreated;

  Future<BookingPage> page({required int page, required String status}) async {
    final data = await api.page(page: page, status: status);
    return BookingPage(
      List.unmodifiable(
        (data['data'] as List).map(
          (row) => Membership(row as Map<String, dynamic>),
        ),
      ),
      page < (data['last_page'] as int) ? page + 1 : null,
      data['total'] as int?,
    );
  }

  Future<Membership> details(String id) async =>
      Membership(await api.details(id));
  Future<Map<String, dynamic>> cancel(String id) => api.cancel(id);
  Future<Map<String, dynamic>> access(String id) => api.access(id);
  Future<Membership> create(Map<String, dynamic> body) async {
    final booking = Membership(await api.create(body));
    onCreated?.call();
    return booking;
  }

  Future<Map<String, dynamic>> checkout(String id, String language) =>
      api.checkout(id, language);
  Future<Map<String, dynamic>> checkPayment(
    String reference, {
    required bool closed,
  }) => api.checkPayment(reference, closed: closed);
  Future<Map<String, dynamic>> wallet(String id) => api.wallet(id);
  Future<Map<String, dynamic>> addToWallet(String id, String provider) =>
      api.addToWallet(id, provider);

  Future<bool> onlinePaymentAvailable() async {
    const cacheKey = 'payment-options:${ApiConfig.baseUrl}';
    const lifetime = Duration(days: 7);
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(cacheKey);
      if (jsonDecode(raw ?? 'null') case {
        'online': final bool online,
        'savedAt': final int savedAt,
      }) {
        final age = DateTime.now().millisecondsSinceEpoch - savedAt;
        if (age >= 0 && age < lifetime.inMilliseconds) return online;
      }
    } catch (_) {
      // A corrupt or unavailable cache should never prevent checkout.
    }

    final options = await api.paymentOptions();
    final online = options['online'];
    if (online is! bool) throw const FormatException('Invalid payment options');
    try {
      await preferences?.setString(
        cacheKey,
        jsonEncode({
          'online': online,
          'savedAt': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } catch (_) {
      // Use the server response even if storage is unavailable.
    }
    return online;
  }
}
