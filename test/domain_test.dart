import 'package:flutter_test/flutter_test.dart';
import 'package:taka_wai/core/utils/validators.dart';
import 'package:taka_wai/features/devices/domain/device.dart';
import 'package:taka_wai/features/energy_calculator/domain/energy_summary.dart';
import 'package:taka_wai/features/energy_calculator/domain/tariff.dart';
import 'package:taka_wai/features/reports/domain/report_builder.dart';
import 'package:taka_wai/features/smart_analysis/domain/analysis_engine.dart';

Device dev(String id, DeviceCategory c, double w, double h,
        {int days = 30, int q = 1, double? tariff}) =>
    Device(id: id, name: id, category: c, watts: w, dailyHours: h, monthlyDays: days, quantity: q, customTariff: tariff);

void main() {
  group('energy calculation', () {
    test('formula: 1000W x 1h x 30d x 1 = 30 kWh', () {
      expect(EnergyCalculator.monthlyKwh(1000, 1, 30, 1), 30);
    });
    test('quantity multiplies', () {
      expect(EnergyCalculator.monthlyKwh(10, 6, 30, 8), closeTo(14.4, 1e-9));
    });
    test('zero values give zero', () {
      expect(EnergyCalculator.monthlyKwh(0, 5, 30, 1), 0);
      expect(EnergyCalculator.monthlyKwh(100, 0, 30, 1), 0);
      expect(EnergyCalculator.monthlyKwh(100, 5, 0, 1), 0);
      expect(EnergyCalculator.monthlyKwh(100, 5, 30, 0), 0);
    });
    test('negative and non-finite values never produce negative/NaN', () {
      expect(EnergyCalculator.monthlyKwh(-100, 5, 30, 1), 0);
      expect(EnergyCalculator.monthlyKwh(100, -5, 30, 1), 0);
      expect(EnergyCalculator.monthlyKwh(double.nan, 5, 30, 1), 0);
      expect(EnergyCalculator.monthlyKwh(double.infinity, 5, 30, 1), 0);
    });
    test('large numbers stay finite', () {
      final v = EnergyCalculator.monthlyKwh(100000, 24, 31, 1000);
      expect(v.isFinite, isTrue);
      expect(v, 74400000);
    });
    test('decimals', () {
      expect(EnergyCalculator.monthlyKwh(7.5, 2.5, 30, 1), closeTo(0.5625, 1e-9));
    });
  });

  group('tariff', () {
    test('flat', () {
      expect(const TariffPlan(flat: 2).cost(100), 200);
    });
    test('zero and negative energy cost nothing', () {
      expect(const TariffPlan(flat: 2).cost(0), 0);
      expect(const TariffPlan(flat: 2).cost(-5), 0);
    });
    test('tiered progressive', () {
      const p = TariffPlan(flat: 0, tiers: [TariffTier(50, 1), TariffTier(150, 2), TariffTier(null, 3)]);
      expect(p.cost(30), 30);
      expect(p.cost(50), 50);
      expect(p.cost(100), 50 + 50 * 2);
      expect(p.cost(200), 50 + 100 * 2 + 50 * 3);
    });
    test('zero tariff gives zero cost', () {
      expect(const TariffPlan(flat: 0).cost(500), 0);
    });
    test('summary: custom tariff overrides, others share plan cost', () {
      final s = EnergySummary.compute([
        dev('a', DeviceCategory.fan, 1000, 1), // 30 kWh
        dev('b', DeviceCategory.fan, 1000, 1), // 30 kWh
        dev('c', DeviceCategory.fan, 1000, 1, tariff: 5), // 30 kWh custom
      ], const TariffPlan(flat: 2));
      expect(s.monthlyKwh, 90);
      expect(s.monthlyCost, closeTo(60 * 2 + 30 * 5, 1e-9));
      expect(s.dailyKwh, 3);
      expect(s.annualKwh, 1080);
      expect(s.usages.first.share, closeTo(1 / 3, 1e-9));
    });
    test('empty summary is zero', () {
      final s = EnergySummary.compute([], const TariffPlan(flat: 2));
      expect(s.monthlyKwh, 0);
      expect(s.monthlyCost, 0);
      expect(s.deviceCount, 0);
    });
  });

  group('validators', () {
    test('parse arabic digits and comma', () {
      expect(Validators.parseNumber('١٢٫٥'), 12.5);
      expect(Validators.parseNumber('12,5'), 12.5);
      expect(Validators.parseNumber(' 7 '), 7);
    });
    test('rejects garbage', () {
      expect(Validators.parseNumber(''), isNull);
      expect(Validators.parseNumber('abc'), isNull);
      expect(Validators.parseNumber('1e5'), isNull);
      expect(Validators.parseNumber('1.2.3'), isNull);
      expect(Validators.parseNumber('NaN'), isNull);
      expect(Validators.parseNumber('Infinity'), isNull);
    });
    test('watts', () {
      expect(Validators.watts(''), 'err_required');
      expect(Validators.watts('0'), isNotNull);
      expect(Validators.watts('-5'), 'err_negative');
      expect(Validators.watts('abc'), 'err_number');
      expect(Validators.watts('100001'), 'err_too_large');
      expect(Validators.watts('1500'), isNull);
      expect(Validators.watts('7.5'), isNull);
    });
    test('hours limited to 24', () {
      expect(Validators.hours('24'), isNull);
      expect(Validators.hours('24.5'), 'err_too_large');
      expect(Validators.hours('0'), isNotNull);
    });
    test('days integer 1..31', () {
      expect(Validators.days('30'), isNull);
      expect(Validators.days('32'), 'err_too_large');
      expect(Validators.days('0'), isNotNull);
      expect(Validators.days('2.5'), 'err_integer');
    });
    test('quantity integer', () {
      expect(Validators.quantity('3'), isNull);
      expect(Validators.quantity('1.5'), 'err_integer');
      expect(Validators.quantity('1001'), 'err_too_large');
    });
    test('optional tariff', () {
      expect(Validators.optionalTariff(''), isNull);
      expect(Validators.optionalTariff('1.5'), isNull);
      expect(Validators.optionalTariff('-1'), 'err_negative');
    });
    test('name', () {
      expect(Validators.name('  '), 'err_name_required');
      expect(Validators.name('x' * 51), 'err_name_long');
      expect(Validators.name('Fridge'), isNull);
    });
  });

  group('analysis engine', () {
    const engine = RuleBasedAnalysisEngine();
    EnergySummary sum(List<Device> d) => EnergySummary.compute(d, const TariffPlan(flat: 1));

    test('no devices gives no recommendations', () {
      final r = engine.analyze(EnergySummary.empty, monthlyTargetKwh: 100);
      expect(r.recommendations, isEmpty);
      expect(r.overTarget, isFalse);
    });
    test('long AC use gives a reduce rec with computed saving', () {
      final r = engine.analyze(sum([dev('ac', DeviceCategory.airConditioner, 1500, 10), dev('tv', DeviceCategory.television, 100, 2)]), monthlyTargetKwh: 0);
      final rec = r.recommendations.firstWhere((x) => x.kind == RecKind.reduceUsage);
      expect(rec.deviceId, 'ac');
      // 10h > 8h limit so it suggests cutting 2h/day: 1500*2*30/1000 = 90 kWh
      expect(rec.savingsKwh, closeTo(90, 1e-9));
      expect(rec.savingsCost, closeTo(90, 1e-9));
    });
    test('short AC use (2h) gives no reduce rec', () {
      final r = engine.analyze(sum([dev('ac', DeviceCategory.airConditioner, 1500, 2)]), monthlyTargetKwh: 0);
      expect(r.recommendations.where((x) => x.kind == RecKind.reduceUsage), isEmpty);
    });
    test('over target is detected', () {
      final r = engine.analyze(sum([dev('h', DeviceCategory.heater, 2000, 5)]), monthlyTargetKwh: 100);
      expect(r.overTarget, isTrue);
      expect(r.targetUsedRatio, closeTo(3.0, 1e-9));
      expect(r.recommendations.any((x) => x.kind == RecKind.overTarget), isTrue);
    });
    test('under target has no overTarget rec', () {
      final r = engine.analyze(sum([dev('f', DeviceCategory.fan, 60, 4)]), monthlyTargetKwh: 500);
      expect(r.overTarget, isFalse);
      expect(r.recommendations.any((x) => x.kind == RecKind.overTarget), isFalse);
    });
    test('near target', () {
      final r = engine.analyze(sum([dev('f', DeviceCategory.fan, 1000, 1)]), monthlyTargetKwh: 32);
      expect(r.recommendations.any((x) => x.kind == RecKind.nearTarget), isTrue);
    });
    test('dominant device flagged only with several devices', () {
      final one = engine.analyze(sum([dev('a', DeviceCategory.other, 1000, 5)]), monthlyTargetKwh: 0);
      expect(one.recommendations.any((x) => x.kind == RecKind.topConsumer), isFalse);
      final many = engine.analyze(sum([dev('a', DeviceCategory.other, 1000, 5), dev('b', DeviceCategory.other, 10, 1)]), monthlyTargetKwh: 0);
      expect(many.recommendations.any((x) => x.kind == RecKind.topConsumer && x.deviceId == 'a'), isTrue);
    });
    test('unusually high total flagged', () {
      final r = engine.analyze(sum([dev('a', DeviceCategory.other, 1000, 21)]), monthlyTargetKwh: 0);
      expect(r.highConsumption, isTrue);
    });
    test('fridge check carries no invented savings', () {
      final r = engine.analyze(sum([dev('fr', DeviceCategory.refrigerator, 500, 24), dev('tv', DeviceCategory.television, 50, 1)]), monthlyTargetKwh: 0);
      final rec = r.recommendations.firstWhere((x) => x.kind == RecKind.efficiencyCheck);
      expect(rec.savingsKwh, 0);
    });
    test('sorted by priority then savings', () {
      final r = engine.analyze(sum([dev('ac', DeviceCategory.airConditioner, 1500, 12), dev('l', DeviceCategory.lighting, 10, 12, q: 5)]), monthlyTargetKwh: 100);
      for (var i = 1; i < r.recommendations.length; i++) {
        expect(r.recommendations[i - 1].priority.index <= r.recommendations[i].priority.index, isTrue);
      }
    });
  });

  group('reports', () {
    final s = EnergySummary.compute([dev('a', DeviceCategory.fan, 1000, 1)], const TariffPlan(flat: 2));
    test('period scaling', () {
      expect(ReportBuilder.build(s, ReportPeriod.monthly).kwh, 30);
      expect(ReportBuilder.build(s, ReportPeriod.daily).kwh, closeTo(1, 1e-9));
      expect(ReportBuilder.build(s, ReportPeriod.weekly).kwh, closeTo(7, 1e-9));
      expect(ReportBuilder.build(s, ReportPeriod.annual).kwh, 360);
      expect(ReportBuilder.build(s, ReportPeriod.annual).cost, 720);
    });
    test('csv has BOM, header, total, and neutralises formulas', () {
      final evil = EnergySummary.compute([dev('=HYPERLINK("x")', DeviceCategory.fan, 100, 1)], const TariffPlan(flat: 1));
      final csv = ReportBuilder.toCsv(ReportBuilder.build(evil, ReportPeriod.monthly), currency: 'EGP');
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv.contains('device,category,kwh,cost_EGP'), isTrue);
      expect(csv.contains('"\'=HYPERLINK'), isTrue);
      expect(csv.contains('TOTAL'), isTrue);
    });
  });
}
