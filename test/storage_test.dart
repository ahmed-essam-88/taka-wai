import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:taka_wai/core/services/providers.dart';
import 'package:taka_wai/core/services/store.dart';
import 'package:taka_wai/features/challenges/data/progress.dart';
import 'package:taka_wai/features/challenges/domain/challenges.dart';
import 'package:taka_wai/features/devices/domain/device.dart';
import 'package:taka_wai/features/energy_calculator/domain/energy_summary.dart';
import 'package:taka_wai/features/energy_calculator/domain/tariff.dart';
import 'package:taka_wai/features/settings/domain/settings.dart';

Future<(Store, Directory)> openStore() async {
  final dir = await Directory.systemTemp.createTemp('taka');
  Hive.init(dir.path);
  final id = DateTime.now().microsecondsSinceEpoch;
  final s = Store(
    await Hive.openBox<String>('d$id'),
    await Hive.openBox<String>('s$id'),
    await Hive.openBox<String>('r$id'),
    await Hive.openBox<String>('p$id'),
  );
  return (s, dir);
}

ProviderContainer container(Store s) =>
    ProviderContainer(overrides: [storeProvider.overrideWithValue(s)]);

void main() {
  late Store store;
  late Directory dir;
  setUp(() async {
    final r = await openStore();
    store = r.$1;
    dir = r.$2;
  });
  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  const d1 = Device(id: '1', name: 'AC', category: DeviceCategory.airConditioner, watts: 1500, dailyHours: 8, monthlyDays: 30, quantity: 1, customTariff: 2.5);

  test('devices persist across containers (add, edit, delete)', () async {
    var c = container(store);
    await c.read(realDevicesProvider.notifier).save(d1);
    await c.read(realDevicesProvider.notifier).save(d1.copyWith(watts: 1200));
    c.dispose();
    c = container(store);
    final list = c.read(realDevicesProvider);
    expect(list.length, 1);
    expect(list.first.watts, 1200);
    expect(list.first.customTariff, 2.5);
    await c.read(realDevicesProvider.notifier).remove('1');
    c.dispose();
    c = container(store);
    expect(c.read(realDevicesProvider), isEmpty);
    c.dispose();
  });

  test('settings round trip incl. tiers', () async {
    var c = container(store);
    await c.read(settingsProvider.notifier).update(const AppSettings(
        lang: 'en', flatTariff: 1.7, tariffConfigured: true, monthlyTargetKwh: 250, tiers: [TariffTier(100, 1), TariffTier(null, 2)], demoMode: true));
    c.dispose();
    c = container(store);
    final s = c.read(settingsProvider);
    expect(s.lang, 'en');
    expect(s.tiers.length, 2);
    expect(s.tiers.last.upToKwh, isNull);
    expect(s.monthlyTargetKwh, 250);
    expect(s.demoMode, isTrue);
    c.dispose();
  });

  test('corrupt stored data does not crash', () async {
    await store.devices.put('x', '{not json');
    await store.settings.put('app', '[]');
    await store.records.put('list', 'zzz');
    await store.progress.put('state', 'zzz');
    final c = container(store);
    expect(c.read(realDevicesProvider), isEmpty);
    expect(c.read(settingsProvider).lang, 'ar');
    expect(c.read(recordsProvider), isEmpty);
    expect(c.read(progressProvider).points, 0);
    c.dispose();
  });

  test('records snapshot once per day, replaced on update, skipped when empty', () async {
    final c = container(store);
    final n = c.read(recordsProvider.notifier);
    await n.snapshot(EnergySummary.empty);
    expect(c.read(recordsProvider), isEmpty);
    final s1 = EnergySummary.compute([d1], const TariffPlan(flat: 1));
    await n.snapshot(s1, now: DateTime(2026, 11, 1));
    await n.snapshot(s1, now: DateTime(2026, 11, 1));
    await n.snapshot(s1, now: DateTime(2026, 11, 2));
    expect(c.read(recordsProvider).length, 2);
    c.dispose();
    final c2 = container(store);
    expect(c2.read(recordsProvider).length, 2);
    c2.dispose();
  });

  test('demo mode shows sample devices without touching real ones', () async {
    final c = container(store);
    await c.read(realDevicesProvider.notifier).save(d1);
    await c.read(settingsProvider.notifier).update(const AppSettings(demoMode: true));
    expect(c.read(devicesProvider).length, greaterThan(1));
    expect(c.read(realDevicesProvider).length, 1);
    c.dispose();
  });

  group('challenges and rewards', () {
    final daily = challengeList.firstWhere((c) => c.id == 'd_lights');
    test('complete once per period and persist', () async {
      var c = container(store);
      final n = c.read(progressProvider.notifier);
      final t = DateTime(2026, 11, 26, 10);
      expect(await n.complete(daily, now: t), isTrue);
      expect(await n.complete(daily, now: t), isFalse);
      expect(n.isDone(daily, t), isTrue);
      expect(n.isDone(daily, DateTime(2026, 11, 27)), isFalse);
      expect(c.read(progressProvider).points, daily.points);
      expect(c.read(progressProvider).badges.containsKey('b_first'), isTrue);
      c.dispose();
      c = container(store);
      expect(c.read(progressProvider).points, daily.points);
      expect(c.read(progressProvider).completions.length, 1);
      c.dispose();
    });
    test('points badges unlock', () async {
      final c = container(store);
      final n = c.read(progressProvider.notifier);
      await n.complete(challengeList.firstWhere((c) => c.id == 'm_target'), now: DateTime(2026, 11, 1));
      expect(c.read(progressProvider).badges.containsKey('b_50'), isTrue);
      expect(c.read(progressProvider).badges.containsKey('b_150'), isTrue);
      expect(c.read(progressProvider).badges.containsKey('b_300'), isFalse);
      c.dispose();
    });
    test('streak badge after 3 distinct days', () async {
      final c = container(store);
      final n = c.read(progressProvider.notifier);
      for (final d in [1, 2, 3]) {
        await n.complete(daily, now: DateTime(2026, 11, d));
      }
      expect(c.read(progressProvider).badges.containsKey('b_streak3'), isTrue);
      c.dispose();
    });
    test('quiz scoring keeps best score and unlocks perfect badge', () async {
      final c = container(store);
      final n = c.read(progressProvider.notifier);
      await n.recordQuiz('l_kwh', 1, 3);
      await n.recordQuiz('l_kwh', 0, 3);
      expect(c.read(progressProvider).quizBest['l_kwh'], 1);
      expect(c.read(progressProvider).badges.containsKey('b_quiz'), isFalse);
      await n.recordQuiz('l_kwh', 3, 3);
      expect(c.read(progressProvider).quizBest['l_kwh'], 3);
      expect(c.read(progressProvider).badges.containsKey('b_quiz'), isTrue);
      expect(c.read(progressProvider).points, 15);
      c.dispose();
    });
    test('period keys', () {
      expect(periodKey(ChallengeKind.daily, DateTime(2026, 3, 5)), '2026-03-05');
      expect(periodKey(ChallengeKind.monthly, DateTime(2026, 3, 5)), '2026-03');
      expect(periodKey(ChallengeKind.weekly, DateTime(2026, 11, 26)) == periodKey(ChallengeKind.weekly, DateTime(2026, 11, 25)), isTrue);
    });
  });
}
