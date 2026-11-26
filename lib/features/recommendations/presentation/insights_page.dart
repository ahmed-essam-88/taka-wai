import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/common.dart';
import '../../devices/presentation/devices_page.dart' show categoryIcon;
import '../../smart_analysis/domain/analysis_engine.dart';
import 'rec_text.dart';

class InsightsPage extends ConsumerWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final a = ref.watch(analysisProvider);
    final s = ref.watch(summaryProvider);
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('ins_title'))),
      body: s.usages.isEmpty
          ? EmptyState(title: l.t('ins_empty_title'), body: l.t('ins_empty_body'))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              Text(l.t('ins_subtitle'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600)),
              const SizedBox(height: 12),
              if (settings.demoMode) ...[
                InfoBanner(text: l.t('demo_banner'), icon: Icons.science_rounded),
                const SizedBox(height: 10),
              ],
              if (a.overTarget)
                Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InfoBanner(text: l.t('ins_alert_over'), color: Brand.red, icon: Icons.warning_amber_rounded)),
              if (a.highConsumption)
                Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InfoBanner(text: l.t('ins_alert_high'), color: Brand.orange, icon: Icons.bolt_rounded)),
              Text(l.t('ins_summary_top'), style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              PremiumCard(
                child: Column(children: [
                  for (final u in s.usages.take(3))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        Icon(categoryIcon(u.device.category), color: Brand.blue, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(u.device.name, overflow: TextOverflow.ellipsis)),
                        Text('${l.n(u.share * 100, decimals: 0)}%',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              if (a.potentialSavingsKwh > 0)
                PremiumCard(
                  gradient: const LinearGradient(colors: [Color(0xFF1B8F63), Brand.green]),
                  child: Row(children: [
                    const Icon(Icons.eco_rounded, color: Colors.white, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.t('ins_potential'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        Text(
                            '${l.n(a.potentialSavingsKwh, decimals: 0)} ${l.t('kwh')} • ${l.n(a.potentialSavingsCost, decimals: 2)} ${settings.currency} ${l.t('per_month')}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ]),
                ),
              const SizedBox(height: 14),
              if (a.recommendations.isEmpty)
                EmptyState(title: l.t('ins_empty_title'), body: l.t('ins_empty_body'))
              else
                for (final r in a.recommendations) ...[
                  RecommendationCard(rec: r, currency: settings.currency),
                  const SizedBox(height: 12),
                ],
            ]),
    );
  }
}

class RecommendationCard extends StatelessWidget {
  final Recommendation rec;
  final String currency;
  final bool compact;
  const RecommendationCard({super.key, required this.rec, required this.currency, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = renderRec(l, rec);
    final c = priorityColor(rec.priority.index);
    final prio = ['prio_high', 'prio_medium', 'prio_low'][rec.priority.index];
    return PremiumCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
            child: Text('${l.t('ins_priority')}: ${l.t(prio)}',
                style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          const Spacer(),
          if (rec.deviceName != null)
            Flexible(
              child: Text('${l.t('ins_device')}: ${rec.deviceName}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ),
        ]),
        const SizedBox(height: 10),
        Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        if (!compact) ...[
          const SizedBox(height: 6),
          Text(t.body, style: TextStyle(color: Colors.grey.shade700, height: 1.5)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Brand.blue.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.lightbulb_outline_rounded, size: 18, color: Brand.blue),
              const SizedBox(width: 8),
              Expanded(child: Text('${l.t('ins_action')}: ${t.action}', style: const TextStyle(fontSize: 12.5, height: 1.5))),
            ]),
          ),
          const SizedBox(height: 10),
          rec.savingsKwh > 0
              ? Row(children: [
                  _chip(Icons.bolt_rounded, '${l.t('ins_saving_kwh')}: ${l.n(rec.savingsKwh, decimals: 0)} ${l.t('kwh')}', Brand.green),
                  const SizedBox(width: 8),
                  _chip(Icons.savings_rounded, '${l.n(rec.savingsCost, decimals: 2)} $currency', Brand.green),
                ])
              : Text(l.t('ins_savings_none'), style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        ],
      ]),
    );
  }

  Widget _chip(IconData i, String t, Color c) => Flexible(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 14, color: c),
            const SizedBox(width: 4),
            Flexible(child: Text(t, style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
          ]),
        ),
      );
}
