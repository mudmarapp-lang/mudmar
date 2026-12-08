/// Weekdays follow the API: Sunday = 0, Saturday = 6.
class OpeningPeriod {
  const OpeningPeriod({
    required this.weekday,
    required this.opensAt,
    required this.closesAt,
  });
  final int weekday, opensAt, closesAt;
  factory OpeningPeriod.fromJson(Map<String, dynamic> row) => OpeningPeriod(
    weekday: row['weekday'] as int,
    opensAt: _minutes(row['opens_at'] as String),
    closesAt: _minutes(row['closes_at'] as String),
  );
  static int _minutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  // The backend represents all-day opening as 00:00–23:59.
  bool get allDay => opensAt == 0 && closesAt >= 1439;
  bool contains(int minute) =>
      allDay || (minute >= opensAt && minute < closesAt);
  String get label => allDay
      ? 'مفتوح ٢٤ ساعة'
      : '${formatOpeningTime(opensAt)} – ${formatOpeningTime(closesAt)}';
}

class WeeklyHours {
  const WeeklyHours(this.periods);
  final List<OpeningPeriod> periods;
  static const days = [
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];
  static DateTime riyadhTime(DateTime instant) =>
      instant.toUtc().add(const Duration(hours: 3));
  static int today(DateTime instant) => riyadhTime(instant).weekday % 7;
  List<OpeningPeriod> on(int weekday) =>
      periods.where((p) => p.weekday == weekday).toList()
        ..sort((a, b) => a.opensAt.compareTo(b.opensAt));
  String labelFor(int weekday) {
    final hours = on(weekday);
    return periods.isEmpty
        ? 'ساعات العمل غير متاحة'
        : hours.isEmpty
        ? 'مغلق'
        : hours.map((p) => p.label).join('\n');
  }

  bool isOpenAt(DateTime instant) {
    final local = riyadhTime(instant);
    return on(
      local.weekday % 7,
    ).any((p) => p.contains(local.hour * 60 + local.minute));
  }

  String statusAt(DateTime instant) {
    if (periods.isEmpty) return 'ساعات العمل غير متاحة';
    final local = riyadhTime(instant);
    final hours = on(local.weekday % 7);
    final minute = local.hour * 60 + local.minute;
    final current = hours.where((p) => p.contains(minute)).firstOrNull;
    if (current != null) {
      return current.allDay
          ? 'مفتوح ٢٤ ساعة'
          : 'مفتوح الآن · يغلق ${formatOpeningTime(current.closesAt)}';
    }
    final next = hours.where((p) => p.opensAt > minute).firstOrNull;
    return next == null
        ? 'مغلق الآن'
        : 'مغلق الآن · يفتح ${formatOpeningTime(next.opensAt)}';
  }
}

String formatOpeningTime(int minutes) {
  final hour = minutes ~/ 60;
  final digits =
      '${hour % 12 == 0 ? 12 : hour % 12}:${(minutes % 60).toString().padLeft(2, '0')}';
  return '${digits.replaceAllMapped(RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)])} ${hour < 12 ? 'ص' : 'م'}';
}
