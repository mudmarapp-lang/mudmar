import '../../../l10n/localization.dart';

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
  String label(AppLocalizations l10n) => allDay
      ? l10n.openHours
      : '${formatOpeningTime(opensAt, l10n)} – ${formatOpeningTime(closesAt, l10n)}';
}

class WeeklyHours {
  const WeeklyHours(this.periods);
  final List<OpeningPeriod> periods;
  static List<String> days(AppLocalizations l10n) => [
    l10n.sunday,
    l10n.monday,
    l10n.tuesday,
    l10n.wednesday,
    l10n.thursday,
    l10n.friday,
    l10n.saturday,
  ];
  static DateTime riyadhTime(DateTime instant) =>
      instant.toUtc().add(const Duration(hours: 3));
  static int today(DateTime instant) => riyadhTime(instant).weekday % 7;
  List<OpeningPeriod> on(int weekday) =>
      periods.where((p) => p.weekday == weekday).toList()
        ..sort((a, b) => a.opensAt.compareTo(b.opensAt));
  String labelFor(int weekday, AppLocalizations l10n) {
    final hours = on(weekday);
    return periods.isEmpty
        ? l10n.openingHoursUnavailable
        : hours.isEmpty
        ? l10n.closed
        : hours.map((p) => p.label(l10n)).join('\n');
  }

  bool isOpenAt(DateTime instant) {
    final local = riyadhTime(instant);
    return on(
      local.weekday % 7,
    ).any((p) => p.contains(local.hour * 60 + local.minute));
  }

  String statusAt(DateTime instant, AppLocalizations l10n) {
    if (periods.isEmpty) return l10n.openingHoursUnavailable;
    final local = riyadhTime(instant);
    final hours = on(local.weekday % 7);
    final minute = local.hour * 60 + local.minute;
    final current = hours.where((p) => p.contains(minute)).firstOrNull;
    if (current != null) {
      return current.allDay
          ? l10n.openHours
          : l10n.openNowClosesAt(
              (formatOpeningTime(current.closesAt, l10n)).toString(),
            );
    }
    final next = hours.where((p) => p.opensAt > minute).firstOrNull;
    return next == null
        ? l10n.closedNow
        : l10n.closedNowOpensAt(
            (formatOpeningTime(next.opensAt, l10n)).toString(),
          );
  }
}

String formatOpeningTime(int minutes, AppLocalizations l10n) => formatDate(
  DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60),
  l10n.localeName,
  'h:mm a',
);
