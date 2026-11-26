import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/common.dart';
import '../../dashboard/presentation/dashboard_page.dart' show chartColors;
import '../data/export_service.dart';
import '../domain/energy_record.dart';
import '../domain/report_builder.dart';

/// Synthetic trend, only used (and labelled) in demo mode.
List<EnergyRecord> demoTrend(double monthly) {
  final now = DateTime.now();
  return List.generate(14, (i) {
    final d = now.subtract(Duration(days: 13 - i));
    final f = 1.0 + 0.08 * math.sin(i / 2) - i * 0.004;
    return EnergyRecord(EnergyRecord.dateKey(d), monthly * f / 30, monthly * f, 0);
  });
}

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  ReportPeriod _p = ReportPeriod.monthly;
  bool _busy = false;

  Future<void> _export(bool pdf, ReportData r) async {
    final l = L.of(context);
    final cur = ref.read(settingsProvider).currency;
    setState(() => _busy = true);
    try {
      if (pdf) {
        await ExportService.sharePdf(r, l, cur);
      } else {
        await ExportService.shareCsv(r, l, cur);
      }
    } catch (_) {
      if (mounted) showSnack(context, l.t('rep_export_fail'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = ref.watch(summaryProvider);
    final settings = ref.watch(settingsProvider);
    final real = ref.watch(recordsProvider);
    final demo = settings.demoMode;
    final records = demo ? demoTrend(s.monthlyKwh) : real;
    final r = ReportBuilder.build(s, _p);

    return Scaffold(
      appBar: AppBar(title: Text(l.t('rep_title'))),
      body: s.usages.isEmpty
          ? EmptyState(title: l.t('rep_empty'), body: l.t('dev_empty_body'))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              if (demo) ...[
                InfoBanner(text: l.t('demo_banner'), icon: Icons.science_rounded),
                const SizedBox(height: 10),
              ],
              SegmentedButton<ReportPeriod>(
                showSelectedIcon: false,
                segments: [
                  for (final p in ReportPeriod.values)
                    ButtonSegment(value: p, label: Text(l.t('rep_${p.name}'), style: const TextStyle(fontSize: 12))),
                ],
                selected: {_p},
                onSelectionChanged: (v) => setState(() => _p = v.first),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: StatCard(icon: Icons.bolt_rounded, label: l.t('rep_total_energy'), value: l.n(r.kwh, decimals: r.kwh < 10 ? 2 : 1), unit: l.t('kwh'))),
                const SizedBox(width: 12),
                Expanded(child: StatCard(icon: Icons.payments_rounded, label: l.t('rep_total_cost'), value: l.n(r.cost, decimals: 2), unit: settings.currency, color: Brand.orange)),
              ]),
              const SizedBox(height: 14),
              PremiumCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.t('rep_by_device'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 200,
                    child: BarChart(BarChartData(
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: const AxisTitles(),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (v, m) {
                              final i = v.toInt();
                              if (i < 0 || i >= r.devices.length) return const SizedBox();
                              final n = r.devices[i].device.name;
                              return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(n.length > 7 ? '${n.substring(0, 6)}…' : n, style: const TextStyle(fontSize: 9)));
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < r.devices.length; i++)
                          BarChartGroupData(x: i, barRods: [
                            BarChartRodData(
                              toY: r.devices[i].monthlyKwh,
                              color: chartColors[i % chartColors.length],
                              width: 16,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ]),
                      ],
                    )),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              _TrendCard(records: records, demo: demo),
              const SizedBox(height: 14),
              _ProgressCard(records: records),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _export(false, r), icon: const Icon(Icons.table_chart_rounded), label: Text(l.t('rep_export_csv')))),
                const SizedBox(width: 12),
                Expanded(child: FilledButton.icon(onPressed: _busy ? null : () => _export(true, r), icon: const Icon(Icons.picture_as_pdf_rounded), label: Text(l.t('rep_export_pdf')))),
              ]),
              const SizedBox(height: 10),
              Text(l.t('estimated_note'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
            ]),
    );
  }
}

class _TrendCard extends StatelessWidget {
  final List<EnergyRecord> records;
  final bool demo;
  const _TrendCard({required this.records, required this.demo});
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final pts = records.length > 30 ? records.sublist(records.length - 30) : records;
    return PremiumCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.t('rep_trend'), style: const TextStyle(fontWeight: FontWeight.w800)),
        if (demo) Text(l.t('rep_trend_demo'), style: const TextStyle(color: Brand.orange, fontSize: 11)),
        const SizedBox(height: 12),
        if (pts.length < 2)
          Text(l.t('rep_trend_empty'), style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5))
        else
          SizedBox(
            height: 170,
            child: LineChart(LineChartData(
              gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: Colors.grey.withValues(alpha: 0.15), strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(
                topTitles: AxisTitles(), rightTitles: AxisTitles(), bottomTitles: AxisTitles(),
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36)),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [for (var i = 0; i < pts.length; i++) FlSpot(i.toDouble(), pts[i].monthlyKwh)],
                  isCurved: true,
                  color: Brand.blue,
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(show: true, color: Brand.blue.withValues(alpha: 0.10)),
                ),
              ],
            )),
          ),
      ]),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final List<EnergyRecord> records;
  const _ProgressCard({required this.records});
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    String msg;
    Color c = Brand.blue;
    if (records.length < 2 || records.first.monthlyKwh <= 0) {
      msg = l.t('rep_progress_none');
    } else {
      final ch = (records.last.monthlyKwh - records.first.monthlyKwh) / records.first.monthlyKwh * 100;
      if (ch.abs() < 0.5) {
        msg = l.t('rep_progress_same');
      } else if (ch < 0) {
        msg = l.f('rep_progress_down', {'p': l.n(-ch, decimals: 1)});
        c = Brand.green;
      } else {
        msg = l.f('rep_progress_up', {'p': l.n(ch, decimals: 1)});
        c = Brand.orange;
      }
    }
    return PremiumCard(
      child: Row(children: [
        Icon(Icons.trending_down_rounded, color: c),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.t('rep_progress'), style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(msg, style: TextStyle(color: c, fontSize: 12.5)),
        ])),
      ]),
    );
  }
}
