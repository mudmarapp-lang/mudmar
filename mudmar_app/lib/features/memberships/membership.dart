import '../../l10n/localization.dart';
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
  String name(AppLocalizations l10n) => place['name'] as String? ?? l10n.venue;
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
  bool get online => json['confirmation_method'] == 'online';
  bool get pending => json['status'] == 'pending';
  bool get expired =>
      json['status'] == 'expired' ||
      entitlement['status'] == 'expired' ||
      (end != null && !end!.isAfter(DateTime.now())) ||
      entitlement['remaining_sessions'] == 0;
  String status(AppLocalizations l10n) => active
      ? l10n.active
      : pending && online
      ? l10n.paymentPending
      : pending
      ? l10n.awaitingConfirmation
      : expired
      ? l10n.expired
      : json['status'] == 'confirmed'
      ? l10n.confirmed
      : json['status'] == 'completed'
      ? l10n.completed
      : l10n.inactive;
  String packageName(AppLocalizations l10n) =>
      package['name_snapshot'] as String? ??
      (slot['resource'] as Map?)?['name'] as String? ??
      l10n.timedBooking2;
  String duration(AppLocalizations l10n) =>
      package['validity_days_snapshot'] == null
      ? l10n.durationUnavailable
      : membershipDuration(package['validity_days_snapshot'] as int, l10n);
  String price(AppLocalizations l10n) => l10n.sar2(
    (formatNumber(
      json['total_riyal'] as int? ?? 0,
      l10n.localeName,
    )).toString(),
  );
  String method(AppLocalizations l10n) => online
      ? l10n.payOnline
      : json['confirmation_method'] == 'whatsapp'
      ? l10n.whatsapp
      : l10n.payOnArrival;
  String dates(AppLocalizations l10n) => isSlot
      ? '${membershipDate(start, l10n)} · ${membershipTime(start, l10n)} — ${membershipTime(end, l10n)}'
      : pending && online
      ? l10n.paymentPending
      : pending
      ? l10n.requestSentMembershipHasnTStartedYet
      : '${membershipDate(start, l10n)} — ${membershipDate(end, l10n)}';
  String get photo => apiImage(
    (place['cover_image'] as Map?)?['path'] as String? ??
        (place['cover_image'] as Map?)?['url'] as String? ??
        '',
  );
}

String membershipDate(DateTime? date, AppLocalizations l10n) => date == null
    ? l10n.unavailable
    : formatDate(
        date.toUtc().add(const Duration(hours: 3)),
        l10n.localeName,
        'd MMMM y',
      );
String apiImage(String path) => path.isEmpty || path.startsWith('http')
    ? path
    : '${Uri.parse(ApiConfig.baseUrl).origin}/storage/${path.replaceFirst(RegExp(r'^/?storage/'), '')}';

String membershipTime(DateTime? date, AppLocalizations l10n) => date == null
    ? l10n.unavailable
    : formatDate(
        date.toUtc().add(const Duration(hours: 3)),
        l10n.localeName,
        'HH:mm',
      );

String membershipDuration(int days, AppLocalizations l10n) => switch (days) {
  1 => l10n.oneDay,
  7 => l10n.oneWeek,
  30 => l10n.oneMonth,
  90 => l10n.months,
  365 => l10n.oneYear,
  _ => l10n.days((formatNumber(days, l10n.localeName)).toString(), days),
};
