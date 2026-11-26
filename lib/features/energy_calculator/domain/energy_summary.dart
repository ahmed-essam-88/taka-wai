import '../../devices/domain/device.dart';
import 'tariff.dart';

class DeviceUsage {
  final Device device;
  final double monthlyKwh;
  final double monthlyCost;
  final double share; // 0..1 of total kWh
  const DeviceUsage(this.device, this.monthlyKwh, this.monthlyCost, this.share);
  double get dailyKwh => monthlyKwh / 30;
  double get annualKwh => monthlyKwh * 12;
}

class EnergySummary {
  final List<DeviceUsage> usages; // sorted high -> low
  final double monthlyKwh;
  final double monthlyCost;
  const EnergySummary(this.usages, this.monthlyKwh, this.monthlyCost);

  /// Average per calendar day (monthly / 30).
  double get dailyKwh => monthlyKwh / 30;
  double get annualKwh => monthlyKwh * 12;
  double get dailyCost => monthlyCost / 30;
  double get annualCost => monthlyCost * 12;
  int get deviceCount => usages.length;
  int get unitCount => usages.fold(0, (s, u) => s + u.device.quantity);

  static const empty = EnergySummary([], 0, 0);

  /// Devices with a custom tariff are priced at that tariff. All others share
  /// the plan's cost (flat or tiered) in proportion to their kWh.
  static EnergySummary compute(List<Device> devices, TariffPlan plan) {
    if (devices.isEmpty) return empty;
    final total = devices.fold<double>(0, (s, d) => s + d.monthlyKwh);
    final regularKwh = devices
        .where((d) => d.customTariff == null)
        .fold<double>(0, (s, d) => s + d.monthlyKwh);
    final regularCost = plan.cost(regularKwh);
    final usages = devices.map((d) {
      final kwh = d.monthlyKwh;
      final cost = d.customTariff != null
          ? kwh * d.customTariff!
          : (regularKwh > 0 ? regularCost * (kwh / regularKwh) : 0.0);
      return DeviceUsage(d, kwh, cost, total > 0 ? kwh / total : 0);
    }).toList()
      ..sort((a, b) => b.monthlyKwh.compareTo(a.monthlyKwh));
    final totalCost = usages.fold<double>(0, (s, u) => s + u.monthlyCost);
    return EnergySummary(usages, total, totalCost);
  }
}
