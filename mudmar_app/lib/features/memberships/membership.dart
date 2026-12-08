import 'package:intl/intl.dart';
import '../../core/network/api_config.dart';
import '../discovery/domain/venue.dart';

class Membership {
  Membership(this.json);
  final Map<String, dynamic> json;
  Map<String, dynamic> get place =>
      json['place'] as Map<String, dynamic>? ?? {};
  Map<String, dynamic> get package =>
      json['package_booking'] as Map<String, dynamic>? ?? {};
  Map<String, dynamic> get entitlement =>
      package['customer_package'] as Map<String, dynamic>? ?? {};
  Map<String, dynamic> get slot =>
      json['slot_booking'] as Map<String, dynamic>? ?? {};
  String get id => '${json['id']}';
  String get reference => json['reference'] as String? ?? id;
  String get placeId => '${json['place_id']}';
  String get name => place['name'] as String? ?? 'المكان';
  bool get isSlot => json['type'] == 'slot';
  DateTime? get start =>
      DateTime.tryParse('${entitlement['activated_at'] ?? slot['starts_at']}');
  DateTime? get end =>
      DateTime.tryParse('${entitlement['expires_at'] ?? slot['ends_at']}');
  bool get active =>
      !isSlot &&
      json['status'] == 'confirmed' &&
      entitlement['status'] == 'active' &&
      start != null &&
      !start!.isAfter(DateTime.now()) &&
      end != null &&
      end!.isAfter(DateTime.now()) &&
      (entitlement['remaining_sessions'] == null ||
          (entitlement['remaining_sessions'] as int) > 0);
  bool get pending => json['status'] == 'pending';
  bool get expired =>
      json['status'] == 'expired' ||
      entitlement['status'] == 'expired' ||
      (end != null && !end!.isAfter(DateTime.now())) ||
      entitlement['remaining_sessions'] == 0;
  String get status => active
      ? 'نشط'
      : pending
      ? 'بانتظار التأكيد'
      : expired
      ? 'منتهي'
      : json['status'] == 'confirmed'
      ? 'مؤكد'
      : json['status'] == 'completed'
      ? 'مكتمل'
      : 'غير مفعّل';
  String get packageName =>
      package['name_snapshot'] as String? ??
      (slot['resource'] as Map?)?['name'] as String? ??
      'حجز موعد';
  String get duration => package['validity_days_snapshot'] == null
      ? 'المدة غير متاحة'
      : membershipDuration(package['validity_days_snapshot'] as int);
  String get price => '${arabicNumber(json['total_riyal'] as int? ?? 0)} ر.س';
  String get method =>
      json['confirmation_method'] == 'whatsapp' ? 'واتساب' : 'الدفع عند الوصول';
  String get dates => isSlot
      ? '${membershipDate(start)} · ${membershipTime(start)} — ${membershipTime(end)}'
      : pending
      ? 'الطلب مُرسل · لم يبدأ الاشتراك بعد'
      : '${membershipDate(start)} — ${membershipDate(end)}';
  String get photo => apiImage(
    (place['cover_image'] as Map?)?['path'] as String? ??
        (place['cover_image'] as Map?)?['url'] as String? ??
        '',
  );
}

String membershipDate(DateTime? date) => date == null
    ? 'غير متاح'
    : DateFormat('d MMMM y', 'ar')
          .format(date.toUtc().add(const Duration(hours: 3)))
          .replaceAllMapped(
            RegExp(r'[0-9]'),
            (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
          );
String apiImage(String path) => path.isEmpty || path.startsWith('http')
    ? path
    : '${Uri.parse(ApiConfig.baseUrl).origin}/storage/${path.replaceFirst(RegExp(r'^/?storage/'), '')}';

String membershipTime(DateTime? date) => date == null
    ? 'غير متاح'
    : DateFormat('HH:mm', 'ar')
          .format(date.toUtc().add(const Duration(hours: 3)))
          .replaceAllMapped(
            RegExp(r'[0-9]'),
            (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
          );

String membershipDuration(int days) => switch (days) {
  1 => 'يوم واحد',
  7 => 'أسبوع واحد',
  30 => 'شهر واحد',
  90 => '٣ أشهر',
  365 => 'سنة واحدة',
  _ => '${arabicNumber(days)} يوم',
};
