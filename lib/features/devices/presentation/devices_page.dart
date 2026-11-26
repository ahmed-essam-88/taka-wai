import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/common.dart';
import '../../energy_calculator/domain/energy_summary.dart';
import '../domain/device.dart';
import 'device_form.dart';

IconData categoryIcon(DeviceCategory c) {
  switch (c) {
    case DeviceCategory.airConditioner:
      return Icons.ac_unit_rounded;
    case DeviceCategory.refrigerator:
      return Icons.kitchen_rounded;
    case DeviceCategory.television:
      return Icons.tv_rounded;
    case DeviceCategory.washingMachine:
      return Icons.local_laundry_service_rounded;
    case DeviceCategory.heater:
      return Icons.whatshot_rounded;
    case DeviceCategory.fan:
      return Icons.air_rounded;
    case DeviceCategory.laptop:
      return Icons.laptop_mac_rounded;
    case DeviceCategory.desktop:
      return Icons.desktop_windows_rounded;
    case DeviceCategory.lighting:
      return Icons.lightbulb_rounded;
    case DeviceCategory.waterHeater:
      return Icons.hot_tub_rounded;
    case DeviceCategory.other:
      return Icons.electrical_services_rounded;
  }
}

class DevicesPage extends ConsumerWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final settings = ref.watch(settingsProvider);
    final summary = ref.watch(summaryProvider);
    final demo = settings.demoMode;

    void add() {
      if (demo) {
        showSnack(context, l.t('demo_edit_blocked'));
        return;
      }
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DeviceFormPage()));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.t('dev_title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add_rounded),
        label: Text(l.t('dev_add')),
      ),
      body: summary.usages.isEmpty
          ? EmptyState(
              title: l.t('dev_empty_title'),
              body: l.t('dev_empty_body'),
              actionLabel: l.t('dev_add'),
              onAction: add)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                if (demo) ...[
                  InfoBanner(text: l.t('demo_banner'), icon: Icons.science_rounded),
                  const SizedBox(height: 12),
                ],
                _TotalBar(summary: summary, currency: settings.currency),
                const SizedBox(height: 12),
                for (final u in summary.usages) ...[
                  _DeviceTile(usage: u, currency: settings.currency, demo: demo),
                  const SizedBox(height: 10),
                ],
                Text(l.t('estimated_note'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
              ],
            ),
    );
  }
}

class _TotalBar extends StatelessWidget {
  final EnergySummary summary;
  final String currency;
  const _TotalBar({required this.summary, required this.currency});
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return PremiumCard(
      gradient: Brand.gradient,
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.t('calc_total'), style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 4),
            Text('${l.n(summary.monthlyKwh)} ${l.t('kwh')}',
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
            Text(l.t('per_month'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${l.n(summary.monthlyCost, decimals: 2)} $currency',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          Text('${l.n(summary.annualKwh, decimals: 0)} ${l.t('kwh')} ${l.t('calc_annual')}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ]),
    );
  }
}

class _DeviceTile extends ConsumerWidget {
  final DeviceUsage usage;
  final String currency;
  final bool demo;
  const _DeviceTile({required this.usage, required this.currency, required this.demo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final d = usage.device;
    final name = d.name;
    return Dismissible(
      key: ValueKey(d.id),
      direction: demo ? DismissDirection.none : DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDialog(context,
          title: l.t('dev_delete_title'),
          body: l.t('dev_delete_body'),
          confirmLabel: l.t('dev_delete')),
      onDismissed: (_) {
        ref.read(realDevicesProvider.notifier).remove(d.id);
        showSnack(context, l.t('dev_deleted'));
      },
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: PremiumCard(
        onTap: demo
            ? () => showSnack(context, l.t('demo_edit_blocked'))
            : () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => DeviceFormPage(device: d))),
        child: Column(children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Brand.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
              child: Icon(categoryIcon(d.category), color: Brand.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                Text(
                    '${l.n(d.watts, decimals: 0)} ${l.t('watt')} • ${l.n(d.dailyHours)} ${l.t('hour')} • ${l.n(d.monthlyDays, decimals: 0)} × ${l.n(d.quantity, decimals: 0)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${l.n(usage.monthlyKwh)} ${l.t('kwh')}', style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('${l.n(usage.monthlyCost, decimals: 2)} $currency',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ]),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: usage.share.clamp(0, 1),
              minHeight: 6,
              backgroundColor: Brand.blue.withValues(alpha: 0.1),
              color: usage.share > 0.35 ? Brand.orange : Brand.blue,
            ),
          ),
        ]),
      ),
    );
  }
}
