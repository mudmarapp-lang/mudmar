import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/network/api_client.dart';
import '../../core/pagination/page.dart';
import '../owner/data/owner_models.dart';

final operationsProvider = Provider<OperationsRepository>(
  (ref) => OperationsRepository(ref.watch(apiClientProvider)),
);

class OperationalBooking {
  OperationalBooking.fromJson(Json data)
    : canConfirm = data.containsKey('allowed_actions')
          ? (data['allowed_actions'] as List).contains('confirm')
          : data['can_confirm'] == true,
      allowedActions = List<String>.from(
        data['allowed_actions'] as List? ?? const [],
      ),
      accessStatus = data['access_status'] as String?,
      blockedReason = data['blocked_reason'] as String?,
      paymentNeedsReview = data['payment_needs_review'] == true,
      canCheckIn = data.containsKey('allowed_actions')
          ? (data['allowed_actions'] as List).contains('check_in')
          : data['can_check_in'] as bool? ?? false,
      id = data['id'] as int,
      placeId = data['place_id'] as int,
      reference = data['reference'] as String,
      placeName = data['place_name'] as String,
      customerName = data['customer_name'] as String,
      customerPhone = data['customer_phone'] as String? ?? '',
      resourceName = data['resource_name'] as String?,
      packageName = data['package_name'] as String?,
      benefitType = data['benefit_type'] as String?,
      remainingSessions = data['remaining_sessions'] as int?,
      validUntil = DateTime.tryParse(data['valid_until'] as String? ?? ''),
      type = data['type'] as String,
      status = (data['booking_status'] ?? data['status']) as String,
      paymentState =
          (data['payment_status'] ?? data['payment_state']) as String?,
      total = data['total_riyal'] as int?,
      collected = data['collected_riyal'] as int?,
      outstanding = data['outstanding_riyal'] as int?,
      starts = DateTime.tryParse(
        (data['valid_from'] ?? data['starts_at']) as String? ?? '',
      ),
      ends = DateTime.tryParse(
        (data['valid_until'] ?? data['ends_at']) as String? ?? '',
      ),
      notes = data['notes'] as String? ?? '',
      createdBy = data['created_by'] as String?;
  final bool canConfirm, canCheckIn, paymentNeedsReview;
  final List<String> allowedActions;
  final String? accessStatus, blockedReason;
  bool allows(String action) => allowedActions.contains(action);
  final int id, placeId;
  final String reference,
      placeName,
      customerName,
      customerPhone,
      type,
      status,
      notes;
  final String? resourceName, packageName, paymentState, createdBy, benefitType;
  final int? remainingSessions;
  final DateTime? validUntil;
  final int? total, collected, outstanding;
  final DateTime? starts, ends;
}

class DashboardData {
  DashboardData.fromJson(Json data)
    : total = jsonObject(data['bookings'])['total'] as int,
      slots = jsonObject(data['bookings'])['slots'] as int,
      packages = jsonObject(data['bookings'])['packages'] as int,
      financial = data['financial'] == null
          ? null
          : jsonObject(data['financial']),
      pending = data['pending_requests'] as int,
      partial = data['financial_scope_is_partial'] as bool,
      abilities = jsonObject(data['abilities']),
      next = data['next_booking'] == null
          ? null
          : OperationalBooking.fromJson(jsonObject(data['next_booking']));
  final int total, slots, packages, pending;
  final bool partial;
  final Json? financial;
  final Json abilities;
  final OperationalBooking? next;
  bool can(String action) => abilities[action] == true;
}

class OperationsRepository {
  OperationsRepository(this.api);
  final ApiClient api;
  Future<Json> get(String path, {Map<String, String> query = const {}}) async =>
      jsonObject(await api.request('GET', path, query: query));
  Future<Json> post(String path, Json body) async =>
      jsonObject(await api.request('POST', path, body: body));
  Future<Page<T>> list<T>(
    String path,
    PageQuery query,
    T Function(Json) decode,
  ) async => Page.fromJson(
    await api.request('GET', path, query: query.parameters),
    decode,
  );
  Future<DashboardData> dashboard({
    int? organization,
    required String date,
  }) async => DashboardData.fromJson(
    await get(
      'owner/dashboard',
      query: {
        'date': date,
        if (organization != null) 'organization_id': '$organization',
      },
    ),
  );
  Future<OperationalBooking> booking(int id) async =>
      OperationalBooking.fromJson(await get('owner/bookings/$id'));
  Future<OperationalBooking> confirmBooking(int id) async =>
      OperationalBooking.fromJson(await post('owner/bookings/$id/confirm', {}));
  Future<OperationalBooking> collectPayment(
    int id,
    int amount,
    String key,
  ) async => OperationalBooking.fromJson(
    await post('owner/bookings/$id/collect-payment', {
      'amount_riyal': amount,
      'idempotency_key': key,
    }),
  );
  Future<OperationalBooking> cancelBooking(int id) async =>
      OperationalBooking.fromJson(await post('owner/bookings/$id/cancel', {}));
  Future<Page<OwnerPlace>> places(PageQuery query, String permission) => list(
    'owner/places',
    PageQuery(
      page: query.page,
      perPage: query.perPage,
      filters: {...query.filters, 'permission': permission},
    ),
    OwnerPlace.fromJson,
  );
  Future<Json> quote(int place, Json data) =>
      post('owner/places/$place/quote', data);
  Future<OperationalBooking> create(int place, Json data) async =>
      OperationalBooking.fromJson(
        await post('owner/places/$place/bookings', data),
      );
  Future<Json> request(int id) => get('owner/booking-requests/$id');
  Future<Json> decide(int id, {String? reason}) => post(
    'owner/booking-requests/$id/${reason == null ? 'accept' : 'reject'}',
    {'reason': ?reason},
  );
  Future<Json> resolve(int place, String code) =>
      post('owner/checkins/resolve', {'place_id': place, 'code': code});
  Future<Json> checkIn(int place, String code, String key) => post(
    'owner/checkins',
    {'place_id': place, 'code': code, 'idempotency_key': key},
  );
}
