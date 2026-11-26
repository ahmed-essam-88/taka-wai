import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/common.dart';
import '../../devices/presentation/device_form.dart';
import '../../recommendations/presentation/insights_page.dart';
import '../../settings/presentation/settings_page.dart';

const chartColors = [Brand.blue, Brand.green, Brand.orange, Brand.sky, Brand.red, Color(0xFF7E57C2), Color(0xFF26A69A), Color(0xFF8D6E63)];

class DashboardPage extends ConsumerWidget {
  final VoidCallback onSeeInsights;
  const DashboardPage({super.key, required this.onSeeInsights});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(summaryProvider);
    final a = ref.watch(analysisProvider);
    final settings = ref.watch(settingsProvider);
    final name = settings.profileName.isEmpty ? l.t('dash_guest') : settings.profileName;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${l.t('dash_hello')}، $name',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600)),
                  Text(l.t('dash_title'),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            if (settings.demoMode) ...[
              InfoBanner(text: l.t('demo_banner'), icon: Icons.science_rounded),
              const SizedBox(height: 10),
            ],
            if (!settings.tariffConfigured && s.usages.isNotEmpty) ...[
              InfoBanner(
                text: l.t('tariff_default_banner'),
                actionLabel: l.t('set_tariff_cta'),
                onAction: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const SettingsPage())),
              ),
              const SizedBox(height: 10),
            ],
            if (s.usages.isEmpty)
              PremiumCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: EmptyState(
                  title: l.t('dash_empty_title'),
                  body: l.t('dash_empty_body'),
                  actionLabel: l.t('dash_add_device'),
                  onAction: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const DeviceFormPage())),
                  extra: TextButton(
                    onPressed: () => ref
                        .read(settingsProvider.notifier)
                        .update(settings.copyWith(demoMode: true)),
                    child: Text(l.t('dash_try_demo')),
                  ),
                ),
              )
            else ...[
              _Hero(),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.2,
                children: [
                  StatCard(icon: Icons.today_rounded, label: l.t('dash_daily'), value: l.n(s.dailyKwh, decimals: 2), unit: l.t('kwh'), color: Brand.sky),
                  StatCard(icon: Icons.calendar_month_rounded, label: l.t('dash_monthly'), value: l.n(s.monthlyKwh), unit: l.t('kwh')),
                  StatCard(icon: Icons.payments_rounded, label: l.t('dash_cost'), value: l.n(s.monthlyCost, decimals: 2), unit: settings.currency, color: Brand.orange),
                  StatCard(icon: Icons.devices_other_rounded, label: l.t('dash_devices'), value: l.n(s.deviceCount, decimals: 0), color: Brand.green),
                ],
              ),
              const SizedBox(height: 12),
              _TargetCard(),
              const SizedBox(height: 12),
              PremiumCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.t('dash_breakdown'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 180,
                    child: Row(children: [
                      Expanded(
                        child: PieChart(PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 36,
                          sections: [
                            for (var i = 0; i < s.usages.length; i++)
                              PieChartSectionData(
                                value: s.usages[i].monthlyKwh <= 0 ? 0.0001 : s.usages[i].monthlyKwh,
                                color: chartColors[i % chartColors.length],
                                radius: 30,
                                showTitle: false,
                              ),
                          ],
                        )),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          for (var i = 0; i < s.usages.length && i < 6; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(children: [
                                Container(width: 10, height: 10, decoration: BoxDecoration(color: chartColors[i % chartColors.length], shape: BoxShape.circle)),
                                const SizedBox(width: 6),
                                Expanded(child: Text(s.usages[i].device.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                                Text('${l.n(s.usages[i].share * 100, decimals: 0)}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ]),
                            ),
                        ]),
                      ),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text(l.t('dash_recs_preview'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                TextButton(onPressed: onSeeInsights, child: Text(l.t('dash_see_all'))),
              ]),
              if (a.recommendations.isEmpty)
                Text(l.t('ins_empty_body'), style: TextStyle(color: Colors.grey.shade600, fontSize: 12))
              else
                for (final r in a.recommendations.take(2)) ...[
                  RecommendationCard(rec: r, currency: settings.currency, compact: true),
                  const SizedBox(height: 10),
                ],
              if (a.potentialSavingsKwh > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      '${l.t('dash_potential')}: ${l.n(a.potentialSavingsKwh, decimals: 0)} ${l.t('kwh')} ${l.t('per_month')}',
                      style: const TextStyle(color: Brand.green, fontWeight: FontWeight.w700, fontSize: 12.5)),
                ),
              const SizedBox(height: 10),
              Text(l.t('estimated_note'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Hero extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(summaryProvider);
    final cur = ref.watch(settingsProvider.select((x) => x.currency));
    return PremiumCard(
      gradient: Brand.gradient,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.t('dash_cost'), style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(l.n(s.monthlyCost, decimals: 2),
              style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(cur, style: const TextStyle(color: Colors.white70))),
        ]),
        const SizedBox(height: 4),
        Text('${l.n(s.monthlyKwh)} ${l.t('kwh')} ${l.t('per_month')} • ${l.n(s.annualKwh, decimals: 0)} ${l.t('kwh')} ${l.t('calc_annual')}',
            style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
      ]),
    );
  }
}

class _TargetCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(summaryProvider);
    final a = ref.watch(analysisProvider);
    final settings = ref.watch(settingsProvider);
    final ratio = a.targetUsedRatio;
    final color = ratio == null ? Brand.blue : (ratio > 1 ? Brand.red : (ratio > 0.9 ? Brand.orange : Brand.green));
    return PremiumCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.flag_rounded, color: Brand.blue, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text('${l.t('dash_target')} • ${l.t('dash_savings')}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 12),
        if (ratio == null) ...[
          Text(l.t('dash_target_none'), style: TextStyle(color: Colors.grey.shade600)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage())),
              child: Text(l.t('dash_target_set')),
            ),
          ),
        ] else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: ratio.clamp(0, 1).toDouble(), minHeight: 10, color: color, backgroundColor: color.withValues(alpha: 0.12)),
          ),
          const SizedBox(height: 8),
          Text('${l.n(ratio * 100, decimals: 0)}% ${l.t('dash_target_used')}',
              style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          Text(
              a.overTarget
                  ? l.f('dash_target_over', {'v': l.n(s.monthlyKwh - settings.monthlyTargetKwh, decimals: 0)})
                  : l.f('dash_target_left', {'v': l.n(settings.monthlyTargetKwh - s.monthlyKwh, decimals: 0)}),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5)),
        ],
      ]),
    );
  }
}
