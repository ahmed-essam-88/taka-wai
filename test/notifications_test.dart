import 'package:flutter_test/flutter_test.dart';
import 'package:taka_wai/features/notifications/notification_plan.dart';
import 'package:taka_wai/features/settings/domain/settings.dart';

void main() {
  test('no reminders by default', () {
    expect(buildPlan(const AppSettings()), isEmpty);
  });

  test('plan matches enabled switches, times and weekdays', () {
    final p = buildPlan(const AppSettings(
        notifDaily: true, notifWeekly: true, notifChallenge: true, notifHour: 7, notifMinute: 30));
    expect(p.length, 3);
    final d = p.firstWhere((e) => e.id == kIdDaily);
    expect([d.hour, d.minute, d.weekday], [7, 30, null]);
    expect(p.firstWhere((e) => e.id == kIdWeekly).weekday, DateTime.friday);
    expect(p.firstWhere((e) => e.id == kIdChallenge).weekday, DateTime.wednesday);
  });

  test('target alert switch does not create a repeating reminder', () {
    expect(buildPlan(const AppSettings(notifTarget: true)), isEmpty);
  });

  test('text follows language and never claims a meter reading', () {
    final ar = buildPlan(const AppSettings(notifDaily: true, lang: 'ar')).first;
    final en = buildPlan(const AppSettings(notifDaily: true, lang: 'en')).first;
    expect(ar.body, isNot(en.body));
    expect(en.body.toLowerCase(), isNot(contains('meter')));
  });

  test('settings json round trip keeps notification fields', () {
    final s = const AppSettings(notifDaily: true, notifTarget: true, notifHour: 6, notifMinute: 15);
    final r = AppSettings.fromJson(s.toJson());
    expect([r.notifDaily, r.notifTarget, r.notifWeekly, r.notifHour, r.notifMinute], [true, true, false, 6, 15]);
  });
}
