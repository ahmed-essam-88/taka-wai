import 'dart:ui' show Locale;
import '../../core/l10n/strings.dart';
import '../settings/domain/settings.dart';

/// One repeating local notification.
class PlannedNotification {
  final int id;
  final String title;
  final String body;
  final int hour;
  final int minute;

  /// DateTime.monday..sunday for weekly repeats, null for daily.
  final int? weekday;
  const PlannedNotification(this.id, this.title, this.body, this.hour,
      this.minute, this.weekday);
}

const kIdDaily = 101;
const kIdWeekly = 102;
const kIdChallenge = 103;
const kIdTarget = 201;

/// Pure function: which repeating reminders the settings ask for.
List<PlannedNotification> buildPlan(AppSettings s) {
  final l = L(Locale(s.lang));
  return [
    if (s.notifDaily)
      PlannedNotification(kIdDaily, l.t('nt_daily_title'), l.t('nt_daily_body'),
          s.notifHour, s.notifMinute, null),
    if (s.notifWeekly)
      PlannedNotification(kIdWeekly, l.t('nt_weekly_title'),
          l.t('nt_weekly_body'), 10, 0, DateTime.friday),
    if (s.notifChallenge)
      PlannedNotification(kIdChallenge, l.t('nt_chal_title'),
          l.t('nt_chal_body'), 18, 0, DateTime.wednesday),
  ];
}
