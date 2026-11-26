import 'dart:convert';
import '../../energy_calculator/domain/energy_summary.dart';

enum ReportPeriod { daily, weekly, monthly, annual }

class ReportData {
  final ReportPeriod period;
  final double kwh;
  final double cost;
  final List<DeviceUsage> devices; // already scaled to the period
  const ReportData(this.period, this.kwh, this.cost, this.devices);
}

/// Scales the monthly estimate to a period. All values are estimates derived
/// from the registered devices.
class ReportBuilder {
  static double factor(ReportPeriod p) {
    switch (p) {
      case ReportPeriod.daily:
        return 1 / 30;
      case ReportPeriod.weekly:
        return 7 / 30;
      case ReportPeriod.monthly:
        return 1;
      case ReportPeriod.annual:
        return 12;
    }
  }

  static ReportData build(EnergySummary s, ReportPeriod p) {
    final f = factor(p);
    return ReportData(
      p,
      s.monthlyKwh * f,
      s.monthlyCost * f,
      s.usages
          .map((u) => DeviceUsage(u.device, u.monthlyKwh * f, u.monthlyCost * f, u.share))
          .toList(),
    );
  }

  /// CSV with a UTF-8 BOM so Excel shows Arabic correctly. Cells are quoted
  /// and formula-leading characters are neutralised.
  static String toCsv(ReportData r, {required String currency}) {
    String q(String v) {
      var s = v;
      if (s.isNotEmpty && '=+-@'.contains(s[0])) s = "'$s";
      return '"${s.replaceAll('"', '""')}"';
    }

    final b = StringBuffer('\uFEFF');
    b.writeln('device,category,kwh,cost_$currency,share_percent');
    for (final u in r.devices) {
      b.writeln([
        q(u.device.name),
        q(u.device.category.name),
        u.monthlyKwh.toStringAsFixed(2),
        u.monthlyCost.toStringAsFixed(2),
        (u.share * 100).toStringAsFixed(1),
      ].join(','));
    }
    b.writeln([
      q('TOTAL (${r.period.name}, estimated)'),
      '""',
      r.kwh.toStringAsFixed(2),
      r.cost.toStringAsFixed(2),
      '100.0'
    ].join(','));
    return b.toString();
  }

  static List<int> csvBytes(String csv) => utf8.encode(csv);
}
