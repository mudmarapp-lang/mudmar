import '../../core/network/authenticated_api.dart';

/// Booking endpoints using the existing authenticated HTTP transport.
class BookingApi {
  BookingApi(this.transport);
  final AuthenticatedApi transport;

  Future<Map<String, dynamic>> page({
    required int page,
    required String status,
  }) => transport.request(
    'bookings?page=$page&per_page=${status == 'upcoming' ? 1 : 10}&status=${Uri.encodeQueryComponent(status)}',
  );
  Future<Map<String, dynamic>> details(String id) =>
      transport.request('bookings/$id');
  Future<Map<String, dynamic>> cancel(String id) =>
      transport.request('bookings/$id/cancel', method: 'POST');
  Future<Map<String, dynamic>> access(String id) =>
      transport.request('bookings/$id/access');
  Future<Map<String, dynamic>> create(Map<String, dynamic> body) =>
      transport.request('bookings', method: 'POST', body: body);
  Future<Map<String, dynamic>> paymentOptions() =>
      transport.request('payment-options');
  Future<Map<String, dynamic>> checkout(String id, String language) =>
      transport.request(
        'bookings/$id/checkout',
        method: 'POST',
        body: {'language': language},
      );
  Future<Map<String, dynamic>> checkPayment(
    String reference, {
    required bool closed,
  }) => transport.request(
    'payments/$reference/check',
    method: 'POST',
    body: {if (closed) 'closed': true},
  );
  Future<Map<String, dynamic>> wallet(String id) =>
      transport.request('bookings/$id/wallet');
  Future<Map<String, dynamic>> addToWallet(String id, String provider) =>
      transport.request(
        'bookings/$id/wallet',
        method: 'POST',
        body: {'provider': provider},
      );
}
