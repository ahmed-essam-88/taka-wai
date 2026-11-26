import 'dart:ui' show Locale;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../../core/l10n/strings.dart';
import '../settings/domain/settings.dart';
import 'notification_plan.dart';

/// Abstraction so tests and non-Android platforms use a no-op.
abstract class NotificationService {
  Future<void> init();

  /// Asks the OS for permission (Android 13+). Returns true when granted.
  Future<bool> requestPermission();

  /// (Re)schedules the repeating reminders from settings.
  Future<void> sync(AppSettings s);

  /// Immediate alert (estimate went over the monthly target).
  Future<void> showTargetAlert(AppSettings s, double usedPercent);
}

class NoopNotificationService implements NotificationService {
  const NoopNotificationService();
  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> sync(AppSettings s) async {}
  @override
  Future<void> showTargetAlert(AppSettings s, double usedPercent) async {}
}

class LocalNotificationService implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channel = AndroidNotificationDetails(
    'taka_wai_reminders',
    'TAKA WAI',
    channelDescription: 'Energy reminders and alerts',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );
  static const _details = NotificationDetails(android: _channel);

  @override
  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('timezone init failed: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final a = _android;
    if (a == null) return false;
    final already = await a.areNotificationsEnabled();
    if (already ?? false) return true;
    return await a.requestNotificationsPermission() ?? false;
  }

  tz.TZDateTime _next(int hour, int minute, int? weekday) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (weekday != null) {
      while (t.weekday != weekday) {
        t = t.add(const Duration(days: 1));
      }
    }
    if (!t.isAfter(now)) t = t.add(Duration(days: weekday == null ? 1 : 7));
    return t;
  }

  @override
  Future<void> sync(AppSettings s) async {
    if (!_ready) return;
    for (final id in [kIdDaily, kIdWeekly, kIdChallenge]) {
      await _plugin.cancel(id: id);
    }
    for (final p in buildPlan(s)) {
      try {
        await _plugin.zonedSchedule(
          id: p.id,
          title: p.title,
          body: p.body,
          scheduledDate: _next(p.hour, p.minute, p.weekday),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: p.weekday == null
              ? DateTimeComponents.time
              : DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (e) {
        debugPrint('schedule failed: $e');
      }
    }
  }

  @override
  Future<void> showTargetAlert(AppSettings s, double usedPercent) async {
    if (!_ready) return;
    final l = L(Locale(s.lang));
    await _plugin.show(
      id: kIdTarget,
      title: l.t('nt_target_title'),
      body: l.f('nt_target_body', {'p': l.n(usedPercent, decimals: 0)}),
      notificationDetails: _details,
    );
  }
}
