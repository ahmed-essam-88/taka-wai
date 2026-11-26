import '../../devices/domain/device.dart';
import '../../energy_calculator/domain/energy_summary.dart';

enum Priority { high, medium, low }

enum RecKind {
  reduceUsage, // lower daily hours of a heavy device
  topConsumer, // dominating share of consumption
  overTarget, // household over monthly target
  highTotal, // unusually high household total
  efficiencyCheck, // always-on device (fridge) : no invented savings
  lightingSwitch, // long lighting hours
  nearTarget, // within 10% of target
}

/// A recommendation computed from the user's own entered data.
/// Text is rendered by the UI layer from [kind] and [params].
class Recommendation {
  final String id;
  final RecKind kind;
  final Priority priority;
  final String? deviceId;
  final String? deviceName;
  final double savingsKwh; // per month
  final double savingsCost; // per month
  final Map<String, double> params;
  const Recommendation({
    required this.id,
    required this.kind,
    required this.priority,
    this.deviceId,
    this.deviceName,
    this.savingsKwh = 0,
    this.savingsCost = 0,
    this.params = const {},
  });
}

class AnalysisResult {
  final List<Recommendation> recommendations;
  final bool overTarget;
  final bool highConsumption;
  final double? targetUsedRatio; // consumption / target, null if no target
  final double potentialSavingsKwh;
  final double potentialSavingsCost;
  const AnalysisResult({
    required this.recommendations,
    required this.overTarget,
    required this.highConsumption,
    required this.targetUsedRatio,
    required this.potentialSavingsKwh,
    required this.potentialSavingsCost,
  });
}

/// Rule-based engine. No machine learning is involved. Every rule is a plain
/// threshold on the data the user entered. [AnalysisEngine] is an interface
/// seam so a different implementation (including an ML one) could be swapped
/// in later without touching the UI.
abstract class AnalysisProvider {
  AnalysisResult analyze(EnergySummary summary, {required double monthlyTargetKwh});
}

class RuleBasedAnalysisEngine implements AnalysisProvider {
  /// Household total (kWh / month) above which consumption is flagged as high.
  /// A heuristic threshold, shown to the user as an estimate-based alert.
  static const highMonthlyKwh = 600.0;
  static const dominantShare = 0.35;
  static const acHoursLimit = 8.0;
  static const heaterHoursLimit = 3.0;
  static const lightingHoursLimit = 8.0;
  static const computerHoursLimit = 10.0;

  const RuleBasedAnalysisEngine();

  @override
  AnalysisResult analyze(EnergySummary s, {required double monthlyTargetKwh}) {
    final recs = <Recommendation>[];
    if (s.usages.isEmpty) {
      return const AnalysisResult(
          recommendations: [],
          overTarget: false,
          highConsumption: false,
          targetUsedRatio: null,
          potentialSavingsKwh: 0,
          potentialSavingsCost: 0);
    }

    final hasTarget = monthlyTargetKwh > 0;
    final ratio = hasTarget ? s.monthlyKwh / monthlyTargetKwh : null;
    final over = hasTarget && s.monthlyKwh > monthlyTargetKwh;
    final high = s.monthlyKwh > highMonthlyKwh;

    double rateOf(DeviceUsage u) =>
        u.monthlyKwh > 0 ? u.monthlyCost / u.monthlyKwh : 0;

    for (final u in s.usages) {
      final d = u.device;
      switch (d.category) {
        case DeviceCategory.airConditioner:
          if (d.dailyHours > 2) {
            final cut = d.dailyHours > acHoursLimit ? 2.0 : 1.0;
            final kwh = EnergyCalculator.monthlyKwh(
                d.watts, cut, d.monthlyDays, d.quantity);
            recs.add(Recommendation(
              id: 'reduce_${d.id}',
              kind: RecKind.reduceUsage,
              priority: u.share >= 0.3 ? Priority.high : Priority.medium,
              deviceId: d.id,
              deviceName: d.name,
              savingsKwh: kwh,
              savingsCost: kwh * rateOf(u),
              params: {'hours': cut},
            ));
          }
        case DeviceCategory.heater:
        case DeviceCategory.waterHeater:
          if (d.dailyHours > heaterHoursLimit) {
            final kwh = EnergyCalculator.monthlyKwh(
                d.watts, 1, d.monthlyDays, d.quantity);
            recs.add(Recommendation(
              id: 'reduce_${d.id}',
              kind: RecKind.reduceUsage,
              priority: u.share >= 0.3 ? Priority.high : Priority.medium,
              deviceId: d.id,
              deviceName: d.name,
              savingsKwh: kwh,
              savingsCost: kwh * rateOf(u),
              params: {'hours': 1},
            ));
          }
        case DeviceCategory.desktop:
        case DeviceCategory.laptop:
        case DeviceCategory.television:
          if (d.dailyHours > computerHoursLimit) {
            final kwh = EnergyCalculator.monthlyKwh(
                d.watts, 2, d.monthlyDays, d.quantity);
            recs.add(Recommendation(
              id: 'reduce_${d.id}',
              kind: RecKind.reduceUsage,
              priority: Priority.low,
              deviceId: d.id,
              deviceName: d.name,
              savingsKwh: kwh,
              savingsCost: kwh * rateOf(u),
              params: {'hours': 2},
            ));
          }
        case DeviceCategory.lighting:
          if (d.dailyHours > lightingHoursLimit) {
            final kwh = EnergyCalculator.monthlyKwh(
                d.watts, 2, d.monthlyDays, d.quantity);
            recs.add(Recommendation(
              id: 'light_${d.id}',
              kind: RecKind.lightingSwitch,
              priority: Priority.low,
              deviceId: d.id,
              deviceName: d.name,
              savingsKwh: kwh,
              savingsCost: kwh * rateOf(u),
              params: {'hours': 2},
            ));
          }
        case DeviceCategory.refrigerator:
          if (u.share >= 0.2 && s.usages.length > 1) {
            recs.add(Recommendation(
              id: 'check_${d.id}',
              kind: RecKind.efficiencyCheck,
              priority: Priority.low,
              deviceId: d.id,
              deviceName: d.name,
              params: {'share': u.share * 100},
            ));
          }
        default:
          break;
      }
    }

    // Dominant device (only meaningful with more than one device).
    final top = s.usages.first;
    if (s.usages.length > 1 && top.share >= dominantShare) {
      recs.add(Recommendation(
        id: 'top_${top.device.id}',
        kind: RecKind.topConsumer,
        priority: top.share >= 0.5 ? Priority.high : Priority.medium,
        deviceId: top.device.id,
        deviceName: top.device.name,
        params: {'share': top.share * 100},
      ));
    }

    if (over) {
      recs.add(Recommendation(
        id: 'over_target',
        kind: RecKind.overTarget,
        priority: Priority.high,
        params: {'excess': s.monthlyKwh - monthlyTargetKwh},
      ));
    } else if (ratio != null && ratio >= 0.9) {
      recs.add(Recommendation(
        id: 'near_target',
        kind: RecKind.nearTarget,
        priority: Priority.medium,
        params: {'left': monthlyTargetKwh - s.monthlyKwh},
      ));
    }
    if (high) {
      recs.add(Recommendation(
        id: 'high_total',
        kind: RecKind.highTotal,
        priority: Priority.high,
        params: {'kwh': s.monthlyKwh, 'limit': highMonthlyKwh},
      ));
    }

    recs.sort((a, b) {
      final p = a.priority.index.compareTo(b.priority.index);
      return p != 0 ? p : b.savingsKwh.compareTo(a.savingsKwh);
    });

    final kwh = recs.fold<double>(0, (t, r) => t + r.savingsKwh);
    final cost = recs.fold<double>(0, (t, r) => t + r.savingsCost);
    return AnalysisResult(
      recommendations: recs,
      overTarget: over,
      highConsumption: high,
      targetUsedRatio: ratio,
      potentialSavingsKwh: kwh,
      potentialSavingsCost: cost,
    );
  }
}
